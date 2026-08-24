VERSION = $(shell ./bottle.py --version)
VENV = build/venv

.PHONY: test
test: venv
	$(VENV)/bin/pytest

# Cython verification (local only). Proves bottle.py compiles and passes the
# test suite under Cython, then removes the compiled module so the canonical
# pure-Python bottle.py is always the importable `bottle`. This deliberately
# leaves no .so behind: `python -m bottle` must keep working in any committed
# state. The compiled artifact is a build-time proof, not a shipped deliverable.
.PHONY: cython
cython: venv
	@status=1; trap 'rm -rf build/temp.* build/lib.* bottle.c bottle*.so; \
		c_status=$$?; \
		if [ $$c_status -ne 0 ]; then echo "!! Cython cleanup FAILED; artifacts may remain" >&2; exit $$c_status; fi; \
		echo "== Compiled module cleaned up; pure bottle.py is restored =="; \
		exit $$status' EXIT; \
	trap 'status=130; exit 130' INT; \
	trap 'status=143; exit 143' TERM; \
	$(VENV)/bin/pip install -q Cython setuptools; \
	status=$$?; \
	if [ $$status -ne 0 ]; then echo "!! pip install of Cython/setuptools FAILED" >&2; exit $$status; fi; \
	$(VENV)/bin/python cython_setup.py build_ext --inplace; \
	status=$$?; \
	if [ $$status -ne 0 ]; then echo "!! Cython build FAILED" >&2; exit $$status; fi; \
	echo "== Cython build OK; running the test suite against the compiled module =="; \
	$(VENV)/bin/pytest; \
	status=$$?; \
	exit $$status

# Remove only the Cython build artifacts, leaving the shared build/venv intact.
.PHONY: cyclean
cyclean:
	rm -rf build/temp.* build/lib.* bottle.c bottle*.so

.PHONY: coverage
coverage: venv
	$(VENV)/bin/pytest -q --cov=bottle --cov-report=term --cov-report=html:build/htmlcov

.PHONY: build
build: test
	$(VENV)/bin/python -m build

.PHONY: docs
docs: venv
	$(VENV)/bin/sphinx-build -b html docs build/docs/html/;

.PHONY: watchdocs
watchdocs: venv
	-mkdir -p build/docs/watch/
	$(VENV)/bin/sphinx-autobuild -b html docs build/docs/watch/;

.PHONY: version
version:
	@echo $(VERSION)

.PHONY: venv
venv: $(VENV)/.installed
$(VENV)/.installed: Makefile pyproject.toml
	test -d $(VENV) || python3 -m venv $(VENV)
	$(VENV)/bin/python3 -m ensurepip
	$(VENV)/bin/pip install -q -U pip
	$(VENV)/bin/pip install -q -e .[dev,docs]
	touch $(VENV)/.installed

.PHONY: venv
clean:
	rm -rf $(VENV) build/ dist/ MANIFEST .coverage .pytest_cache bottle.egg-info 2>/dev/null || true
	find . -name '__pycache__' -exec rm -rf {} +
	find . -name '*.pyc' -exec rm -f {} +
	find . -name '*.pyo' -exec rm -f {} +
	find . -name '*~' -exec rm -f {} +
	find . -name '._*' -exec rm -f {} +
