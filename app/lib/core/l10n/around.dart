/// What a message says before and after one of its holes, for a hole that is
/// not plain text (a dog's name under the highlighter). Where the name stands
/// is up to the language: "It's Fofo." or "यह Fofo है।".
///
/// `aroundHole((name) => l10n.scanItIs(name: name))`
(String before, String after) aroundHole(String Function(String hole) message) {
  const mark = '\uFFFC';
  final text = message(mark);
  final at = text.indexOf(mark);
  assert(at >= 0, 'the message has no such hole');
  return at < 0
      ? (text, '')
      : (text.substring(0, at), text.substring(at + mark.length));
}
