p='test/design_clear_test.dart'
s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,a
    s=s.replace(a,b)
r("""        expect(worn.spec.outerPart, id, reason: what);
""","""        // (Zipped, it is built as the top itself.)
        expect(
          parts.contains('outer') ? worn.spec.outerPart : worn.spec.topPart,
          open ? id : anyOf(id, before.top),
          reason: what,
        );
""")
r("exportFacetGlbInfo(plain).bytes;","exportFacetGlb(plain, design: before.toJson());")
r("exportFacetGlbInfo(worn).bytes","exportFacetGlb(worn, design: on.toJson())")
r("final glb = exportFacetGlbInfo(m).bytes;","final glb = exportFacetGlb(m, design: d.toJson());\n          expect(\n            CharacterDesign.fromJson(glbDesign(glb)).outer,\n            isNull,\n            reason: what,\n          );")
r("""      }
    });
  }
""","""      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
""")
open(p,'w').write(s)
