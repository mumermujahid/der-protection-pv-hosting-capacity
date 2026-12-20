#!/usr/bin/env python3
"""Run the author's testbed unmodified and additionally emit a true-vector PDF.

No science is touched: matplotlib's savefig is wrapped so that every PNG the
script writes is also written as PDF from the same in-memory figure.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import matplotlib
matplotlib.use("Agg")
# Elsevier accepts Arial/Times/Courier/Symbol; Liberation Sans is the
# metric-identical Arial clone and embeds. Set to "Arial" on Windows.
matplotlib.rcParams["font.family"] = "Liberation Sans"
matplotlib.rcParams["pdf.fonttype"] = 42
matplotlib.rcParams["mathtext.fontset"] = "custom"
matplotlib.rcParams["mathtext.rm"] = "Liberation Sans"
matplotlib.rcParams["mathtext.it"] = "Liberation Sans:italic"
matplotlib.rcParams["mathtext.bf"] = "Liberation Sans:bold"

import matplotlib.pyplot as plt

_orig = plt.savefig
def savefig(fname, *a, **k):
    _orig(fname, *a, **k)
    if str(fname).lower().endswith(".png"):
        k.pop("dpi", None)
        _orig(str(fname)[:-4] + ".pdf", *a, format="pdf", **k)
        print("  + vector:", str(fname)[:-4] + ".pdf")
plt.savefig = savefig

import scada_cyber_cross_validation as m
m.run_testbed()
