#!/usr/bin/env python3
# SPDX-License-Identifier: CC0-1.0
# Dedicated to the public domain (CC0 1.0) per this repository's contribution
# policy for AI-assisted submissions (see AGENTS.md).
"""Cython build support for bottle (verification only).

Compiles the canonical ``bottle.py`` into an in-place Cython extension
(``bottle.<tag>.so``) to prove that bottle.py is Cython-compatible and that
the compiled module passes the test suite.

This is a LOCAL VERIFICATION, not a shipped deliverable: ``make cython``
builds the module, runs the suite against it, then cleans up (``make cyclean``)
so the canonical pure-Python ``bottle.py`` is always the importable ``bottle``
module. We deliberately never leave a compiled ``bottle`` that shadows
``bottle.py``, because ``python -m bottle`` cannot run a ``.so`` module.

Usage::

    make cython             # build -> test against compiled module -> clean
    make cyclean            # remove only Cython build artifacts

Requires Cython and setuptools in the active environment.
"""

import sys

from setuptools import Extension, setup
from Cython.Build import cythonize

NAME = "bottle"
SOURCE = "bottle.py"
TAG = f"{NAME}.cpython-{sys.version_info.major}{sys.version_info.minor}"

ext = Extension(
    NAME,
    [SOURCE],
    # Keep the emitted .c next to the source so builds are reproducible and
    # a compiler is only needed on first build.
    depends=[SOURCE],
)

setup(
    name=NAME,
    py_modules=[NAME],
    ext_modules=cythonize(
        [ext],
        language_level=3,
        # annotate=True writes bottle.html (in the HTML report) in-place next
        # to the source for profiling/inspection; set here for discovery only.
        compiler_directives={"language_level": 3},
    ),
    script_args=sys.argv[1:] or ["build_ext", "--inplace"],
)
