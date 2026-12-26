.PHONY: device test check
device:
	cd ZhinOne && bash ci/build.sh --device-only

test:
	cd ZhinOne && bash ci/build.sh
	cd ZhinOne/build/Unified && shasum -a 256 -c SHA256SUMS.txt && grep '^PASS' Simulator.txt

check:
	python3 tools/check.py
