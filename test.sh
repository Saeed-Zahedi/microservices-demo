#!/usr/bin/env bash
# Send one HTTP request to each Online Boutique frontend endpoint and print the result.
# Usage: ./boutique_requests.sh            (default host http://localhost:8080)
#        HOST=http://<ip>:8080 ./boutique_requests.sh

HOST="${HOST:-http://localhost:8080}"
JAR="$(mktemp)"                    # cookie jar so all requests share one session
trap 'rm -f "$JAR"' EXIT

send() {
  local name=$1; shift
  local result
  result=$(curl -s -o /tmp/boutique_body -c "$JAR" -b "$JAR" -m 10 \
           -w "%{http_code} %{time_total}s %{size_download}B" "$@")
  echo "== $name"
  echo "   $* "
  echo "   status/time/size: $result"
  # print the body only for short, non-HTML responses
  if ! grep -qi "<html" /tmp/boutique_body 2>/dev/null; then
    echo "   body: $(head -c 300 /tmp/boutique_body)"
  fi
  echo
}

send "health"            "$HOST/_healthz"
send "home page"         "$HOST/"
send "product page"      "$HOST/product/OLJCESPC7Z"
send "product metadata"  "$HOST/product-meta/OLJCESPC7Z"
send "set currency"      -X POST -d "currency_code=EUR" "$HOST/setCurrency"
send "add to cart"       -X POST -d "product_id=OLJCESPC7Z" -d "quantity=2" "$HOST/cart"
send "view cart"         "$HOST/cart"
send "empty cart"        -X POST "$HOST/cart/empty"
send "add to cart again" -X POST -d "product_id=66VCHSJNUP" -d "quantity=1" "$HOST/cart"
send "checkout"          -X POST \
  -d "email=test@example.com" -d "street_address=1600 Amphitheatre Parkway" \
  -d "zip_code=94043" -d "city=Mountain View" -d "state=CA" -d "country=United States" \
  -d "credit_card_number=4432801561520454" -d "credit_card_expiration_month=1" \
  -d "credit_card_expiration_year=2030" -d "credit_card_cvv=672" \
  "$HOST/cart/checkout"
send "logout"            "$HOST/logout"
send "robots.txt"        "$HOST/robots.txt"

rm -f /tmp/boutique_body