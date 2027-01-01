import re,glob
for p in glob.glob('lib/src/*/*_stage.dart'):
    s=open(p).read()
    n=re.sub(r"(        // \(Something newer was asked for while this was built: skip it)\.\)\n(        if \(!identical\(widget\.controller\.shown, d\) && \w+ != null\) \{\n)(?:          _built\w* = \w+;\n)+(          continue;\n)",
      r"\1.\n        // What is on show is still what it was built from.)\n\2\3",s)
    if n!=s: open(p,'w').write(n); print(p)
