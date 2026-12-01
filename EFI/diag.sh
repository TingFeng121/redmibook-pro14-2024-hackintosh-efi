#!/bin/sh
# ATTEMPT54 diagnostics - run from the macOS installer Terminal:
#     sh /Volumes/EFI/EFI/diag.sh
# Writes diag-*.txt next to itself (on the EFI partition), so they can be read
# back from Windows.

OUT=$(cd "$(dirname "$0")" && pwd)
echo "writing to: $OUT"

# ---------- USB ----------
{
  echo "########## system_profiler SPUSBDataType ##########"
  system_profiler SPUSBDataType 2>&1
} > "$OUT/diag-usb.txt" 2>&1

{
  echo "########## ioreg -p IOUSB ##########"
  ioreg -p IOUSB -w0 -l 2>&1
} > "$OUT/diag-tree.txt" 2>&1

{
  echo "########## AppleUSBXHCI bound? ##########"
  ioreg -p IOService -c AppleUSBXHCI -w0 2>&1 | head -40
  echo
  echo "########## XHCI PCI devices ##########"
  ioreg -p IOService -c IOPCIDevice -w0 2>&1 | grep -iE "7e7d|7ec0|xhci" | head -20
  echo
  echo "########## port properties ##########"
  ioreg -l -w0 2>&1 | grep -iE "port-count|UsbConnector" | head -60
} > "$OUT/diag-xhci.txt" 2>&1

# ---------- I2C / trackpad ----------
{
  echo "########## VoodooI2C / GXTP / PNP0C50 ##########"
  ioreg -l -w0 2>&1 | grep -iE "voodooi2c|gxtp|pnp0c50|int3432|intc108" | head -80
  echo
  echo "########## I2C0 subtree ##########"
  ioreg -p IOService -n I2C0 -r -l 2>&1 | head -60
  echo
  echo "########## all I2C controller classes ##########"
  ioreg -l -w0 2>&1 | grep -iE "AppleIntelLpssI2C|VoodooI2CACPIController|VoodooI2CPCIController" | head -20
  echo
  echo "########## GPI0 ##########"
  ioreg -p IOService -n GPI0 -r -l 2>&1 | head -40
  ioreg -l -w0 2>&1 | grep -iE "VoodooGPIO" | head -10
} > "$OUT/diag-i2c.txt" 2>&1

# ---------- kernel log ----------
{
  echo "########## xhci / usb ##########"
  log show --last 10m 2>/dev/null | grep -iE "xhci|appleusb|usb.*(port|enum|connect|power)" | tail -200
  echo
  echo "########## i2c / voodoo ##########"
  log show --last 10m 2>/dev/null | grep -iE "voodooi2c|i2c-hid|gxtp" | tail -100
} > "$OUT/diag-log.txt" 2>&1

# ---------- summary ----------
{
  echo "########## summary ##########"
  echo "AppleUSBXHCI instances : $(ioreg -p IOService -c AppleUSBXHCI -w0 2>/dev/null | grep -c AppleUSBXHCI)"
  echo "IOUSB entries          : $(ioreg -p IOUSB -w0 2>/dev/null | wc -l)"
  echo "VoodooI2C entries      : $(ioreg -l -w0 2>/dev/null | grep -ci voodooi2c)"
  echo "VoodooI2CHID entries   : $(ioreg -l -w0 2>/dev/null | grep -ci voodooi2chid)"
  echo "GXTP mentions          : $(ioreg -l -w0 2>/dev/null | grep -ci gxtp)"
} > "$OUT/diag-summary.txt" 2>&1

echo "--- done ---"
cat "$OUT/diag-summary.txt"
ls -la "$OUT"/diag-*.txt 2>/dev/null
