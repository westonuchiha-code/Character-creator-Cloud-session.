import re
p='packages/character_kit/lib/src/facet/design.dart'
s=open(p).read()
i=s.index('  CharacterDesign copyWith({'); j=s.index('  /// This design in a part\'s [Colorway]',i)
b=s[i:j]
for f in 'print backPrint allOver treatment sleevePrint backName number outer'.split():
    assert b.count(f'    String? {f},\n')==1
    b=b.replace(f'    String? {f},\n',f'    String? {f} = _asIs,\n')
    assert b.count(f'    {f}: {f} ?? this.{f},\n')==1
    b=b.replace(f'    {f}: {f} ?? this.{f},\n',f'    {f}: identical({f}, _asIs) ? this.{f} : {f},\n')
doc='''  /// What [copyWith]'s clearable fields are when they are left out: not
  /// an id, a name or a number anything has.
  static const _asIs = '\\u0000as is';

  /// This design with the given fields changed; what is left out stays as
  /// it is. The fields that can be empty ([print], [backPrint], [allOver],
  /// [treatment], [sleevePrint], [backName], [number] and [outer]) are
  /// emptied by giving null: `copyWith(outer: null)` takes the outerwear
  /// off. For the others null leaves them as they are. What is carried is
  /// changed with [withWeapon] and [withLeftHand].
'''
s=s[:i]+doc+b+s[j:]
open(p,'w').write(s)
p='apps/puppet_stage/tool/print_sheet_test.dart'
s=open(p).read()
for a,b in [("          print: print,\n          backPrint: back,\n","          // (None given: the outfit's own.)\n          print: print ?? d.print,\n          backPrint: back ?? d.backPrint,\n"),
 ("extra.lastIndexOf(' '))\n              : null,","extra.lastIndexOf(' '))\n              : d.backName,"),
 ("extra.lastIndexOf(' ') + 1)\n              : null,","extra.lastIndexOf(' ') + 1)\n              : d.number,")]:
    assert s.count(a)==1,a
    s=s.replace(a,b)
open(p,'w').write(s)
