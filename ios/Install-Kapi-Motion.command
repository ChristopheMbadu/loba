#!/bin/bash
set -eu
umask 077
cd "$(dirname "$0")"
app="$PWD/build/KapiMotion-8/Loba.app"
if [ ! -d "$app" ]; then echo 'The signed Kapi Motion test build is missing.'; exit 1; fi
codesign --verify --deep --strict "$app"
bundle=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
[ "$bundle" = "com.congolingo.loba" ] || exit 1
work=$(mktemp -d)
trap 'rm -f "$work/phones.json" "$work/phone"; rmdir "$work"' EXIT
echo 'Connect your unlocked iPhone to the Mac. Trust the computer if prompted.'
xcrun devicectl list devices --timeout 40 --json-output "$work/phones.json" >/dev/null
python3 - "$work/phones.json" "$work/phone" <<'PY'
import json,sys
devices=json.load(open(sys.argv[1]))["result"]["devices"]
phones=[]
for device in devices:
    hw=device.get("hardwareProperties",{})
    if hw.get("deviceType","").lower()=="iphone" or str(hw.get("productType","")).startswith("iPhone"):
        phones.append(device)
if not phones: sys.exit("No iPhone found. Check the cable and open Xcode > Window > Devices and Simulators.")
for i,phone in enumerate(phones):
    print(i+1, phone.get("deviceProperties",{}).get("name","iPhone"))
choice="1"
if len(phones)>1:
    print("Enter your iPhone number from this list")
    with open("/dev/tty") as tty: choice=tty.readline().strip()
if not choice.isdigit() or not 1<=int(choice)<=len(phones): sys.exit("No device selected.")
device=phones[int(choice)-1]
print("Selected",device.get("deviceProperties",{}).get("name","iPhone"))
with open(sys.argv[2],"w") as f: f.write(device["identifier"])
PY
target=$(cat "$work/phone")
echo "This replaces the CongoLingo app on the selected phone with the development build."
read -r -p 'Type install to continue, or press Return to cancel > ' choice
case "$choice" in
  [Ii][Nn][Ss][Tt][Aa][Ll][Ll]) ;;
  *) exit 0 ;;
esac
xcrun devicectl device install app --device "$target" "$app" --timeout 120
xcrun devicectl device process launch --device "$target" "$bundle" --timeout 30
echo "Watch Kapi on launch, then finish a perfect lesson to see Elonga."
