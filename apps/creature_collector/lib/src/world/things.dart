/// What things say when they are looked at, by place and by the Room
/// Creator's own name for the thing. A row here is all a thing needs.
library;

const things = <String, Map<String, List<String>>>{
  'bedroom': {
    'inBed': ["Your bed. It's still warm.", 'No. Not today.'],
    'skCrt': [
      'The TV is on.',
      "A man in a grey suit points at a grey map. Fog again, he says. "
          "He doesn't sound surprised.",
    ],
    'skConsole': [
      "Your game console. The controller's lead won't reach the bed. "
          "You've tried.",
    ],
    'apComputer': [
      'Your computer. One message is open.',
      '"Your first day as a Warden is today. Please be on time."',
      "You've read it nine times.",
    ],
    'hmDresser': ['Clean shirts, all folded. You were nervous last night.'],
    'books': [
      "A book about looking after monsters. You've read the first chapter "
          'three times and the rest not at all.',
    ],
  },
};

/// The wall clock is not only looked at.
const wallClock = 'hmWallClock';
