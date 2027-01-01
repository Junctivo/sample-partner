#!/usr/bin/env bash
# Drives every applicable scenario in channelrush-pms-core. Challenge values come
# from the live session brief; room mappings are deliberately learned only after
# the settings pull, exactly as a real integration does.
set -euo pipefail

: "${GATEWAY_URL:?set GATEWAY_URL}"
: "${GATEWAY_KEY:?set GATEWAY_KEY}"
: "${JUNCTIVO_PAT:?set JUNCTIVO_PAT}"
: "${JUNCTIVO_STATE_FILE:?the certify Action must expose its session state file}"
JUNCTIVO_URL="${JUNCTIVO_URL:-https://api.junctivo.com}"
SESSION_ID="$(tr -d '[:space:]' < "$JUNCTIVO_STATE_FILE")"

brief() {
  curl -sSf "$JUNCTIVO_URL/v1/sessions/$SESSION_ID/brief" \
    -H "Authorization: Bearer $JUNCTIVO_PAT" \
    -H "Accept: application/json"
}

request() {
  local method="$1" path="$2" body="${3:-}"
  echo "→ $method $path" >&2
  if [[ -n "$body" ]]; then
    curl -sSf -X "$method" "$GATEWAY_URL$path" \
      -H "X-Junctivo-Key: $GATEWAY_KEY" \
      -H "Content-Type: application/json" \
      --data-binary "$body"
  else
    curl -sSf -X "$method" "$GATEWAY_URL$path" \
      -H "X-Junctivo-Key: $GATEWAY_KEY"
  fi
}

initial="$(brief)"
property_id="$(jq -er '.challenge.property_id' <<< "$initial")"

request GET /api/v2/connectioncheck >/dev/null
request POST /api/v2/settings "$(jq -nc --arg p "$property_id" '{propertyId:$p}')" >/dev/null

for _ in $(seq 1 30); do
  live="$(brief)"
  if jq -e '(.challenge_pending // []) | length == 0' <<< "$live" >/dev/null; then break; fi
  sleep 1
done
jq -e '(.challenge_pending // []) | length == 0' <<< "$live" >/dev/null \
  || { echo "settings-derived challenges did not resolve" >&2; exit 2; }

room_simple="$(jq -er '.challenge.room_simple' <<< "$live")"
room_complex="$(jq -er '.challenge.room_complex' <<< "$live")"
rate="$(jq -er '.challenge.rate_value' <<< "$live")"
single="$(jq -er '.challenge.single_date' <<< "$live")"
range_start="$(jq -er '.challenge.range_start' <<< "$live")"
range_end="$(jq -er '.challenge.range_end' <<< "$live")"
report_start="$(jq -er '.challenge.report_start' <<< "$live")"
year_start="$(jq -er '.challenge.year_start' <<< "$live")"
year_end="$(jq -er '.challenge.year_end' <<< "$live")"
invalid_room="$(jq -er '.challenge.invalid_room' <<< "$live")"
dow="$(jq -c '.challenge.dow_pattern' <<< "$live")"
report_end="$(date -u -d "$report_start +1 month -1 day" +%F)"

item() {
  local room="$1" start="$2" end="$3"
  jq -nc --arg room "$room" --arg start "${start}T00:00:00" --arg end "${end}T00:00:00" \
    --argjson rate "$rate" '{roomTypeId:$room,sellRate:$rate,dateRange:{startDate:$start,endDate:$end}}'
}

simple_item="$(item "$room_simple" "$single" "$single")"
request POST /api/v2/ariupdate "$(jq -nc --arg p "$property_id" --argjson i "$simple_item" '{propertyId:$p,items:[$i]}')" >/dev/null

complex_item="$(jq -nc --arg room "$room_complex" --arg start "${range_start}T00:00:00" \
  --arg end "${range_end}T00:00:00" --argjson rate "$rate" --argjson dow "$dow" \
  '{roomTypeId:$room,sellRate:$rate,minNights:3,maxNights:10,dateRange:{startDate:$start,endDate:$end,
    mon:($dow|index("mon")!=null),tue:($dow|index("tue")!=null),wed:($dow|index("wed")!=null),
    thu:($dow|index("thu")!=null),fri:($dow|index("fri")!=null),sat:($dow|index("sat")!=null),sun:($dow|index("sun")!=null)}}')"
complex_body="$(jq -nc --arg p "$property_id" --argjson i "$complex_item" '{propertyId:$p,items:[$i]}')"
request POST /api/v2/ariupdate "$complex_body" >/dev/null

request POST /api/v2/ari "$(jq -nc --arg p "$property_id" --arg s "${report_start}T00:00:00" \
  --arg e "${report_end}T00:00:00" '{propertyId:$p,dateRange:{startDate:$s,endDate:$e}}')" >/dev/null
request POST /api/v2/ariupdate "$complex_body" >/dev/null

year_item="$(item "$room_simple" "$year_start" "$year_end")"
request POST /api/v2/ariupdate "$(jq -nc --arg p "$property_id" --argjson i "$year_item" '{propertyId:$p,items:[$i]}')" >/dev/null

complex_single="$(item "$room_complex" "$single" "$single")"
request POST /api/v2/ariupdate "$(jq -nc --arg p "$property_id" --argjson a "$simple_item" --argjson b "$complex_single" \
  '{propertyId:$p,items:[$a,$b]}')" >/dev/null

pickup="$(request POST /api/v2/res "$(jq -nc --arg p "$property_id" '{propertyId:$p}')")"
confirm_items="$(jq -c '[.items[] | {reservationConfirmationId, reservationIdClient:("PMS-" + (.reservationConfirmationId|tostring))}]' <<< "$pickup")"
request POST /api/v2/resconfirm "$(jq -nc --arg p "$property_id" --argjson items "$confirm_items" '{propertyId:$p,items:$items}')" >/dev/null

invalid_item="$(item "$invalid_room" "$single" "$single")"
request POST /api/v2/ariupdate "$(jq -nc --arg p "$property_id" --argjson i "$invalid_item" '{propertyId:$p,items:[$i]}')" >/dev/null

echo "all applicable channelrush-pms-core scenarios driven"
