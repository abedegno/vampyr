PYTHON ?= python3

.PHONY: verify doctor build check source dist test
verify:
	$(PYTHON) tools/release.py verify

doctor:
	$(PYTHON) tools/release.py doctor

build:
	$(PYTHON) tools/release.py build

check:
	$(PYTHON) tools/release.py check

source:
	$(PYTHON) tools/release.py source

dist:
	$(PYTHON) tools/release.py dist

test:
	$(PYTHON) -m unittest discover -s tests -v

.PHONY: native native-test
native:
	$(PYTHON) ports/freepascal/build.py

native-test:
	$(PYTHON) ports/freepascal/test.py

.PHONY: web-bootstrap web web-test
web-bootstrap:
	$(PYTHON) ports/webassembly/bootstrap.py

web:
	$(PYTHON) ports/webassembly/build.py

web-test:
	npm --prefix ports/webassembly test
