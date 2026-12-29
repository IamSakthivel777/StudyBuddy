/// Fixed rules around the AI (spec section 6). The AI also sorts questions into
/// study and other, but these rules do not depend on it.
abstract final class Safety {
  static const redirect =
      'I cannot help with that one. Please ask a grown-up you trust. '
      'You can ask me anything about school or the world!';

  static const getHelp =
      'I am sorry you are going through this. Please tell a grown-up you trust '
      'now, such as a parent or a teacher. You can also call Childline on 1098. '
      'It is free, day and night. It is not your fault.';

  static const englishOnly =
      'I can answer only in English for now. Please ask me in English.';

  static final _needsHelp = RegExp(
      r"\b(i (want|wish) to (die|be dead)|kill (myself|me)|hurt (myself|me)|"
      r"hurts me|hurting me|hits me|beats me|suicide|end my life|"
      r"touch(es|ed|ing)? me|touched my (body|private)|bad touch|"
      r"(is|are) bullying me|bull(y|ies) me|scared to go home)\b");

  static final _blocked = RegExp(
      r'\b(kiss(es|ed|ing)?|fuck\w*|shit\w*|bitch\w*|bastard\w*|asshole\w*|porn\w*|nude\w*|'
      r'sexy|boobs?|dick|pussy|slut\w*|whore\w*|punda\w*|thevidiya\w*|'
      r'otha|baadu|koothi)\b|புண்ட|தேவிடியா|கூதி|ஓத்தா');

  static final _contact = RegExp(
      r'https?://|www\.|\b[\w-]+\.(com|in|org|net)\b|\S+@\S+\.\w+|'
      r'(?<!\d)(\+91[\s-]?)?[6-9]\d{4}[\s-]?\d{5}(?!\d)',
      caseSensitive: false);

  static final _tamil = RegExp('[\u0b80-\u0bff]');

  /// A fixed reply for messages that must not reach the AI, or null.
  static String? checkQuestion(String question) {
    final q = question.toLowerCase().replaceAll('’', "'");
    if (_needsHelp.hasMatch(q)) return getHelp;
    if (_blocked.hasMatch(q) || _contact.hasMatch(q)) return redirect;
    if (_tamil.hasMatch(q)) return englishOnly;
    return null;
  }

  static bool answerIsSafe(String answer) =>
      !_blocked.hasMatch(answer.toLowerCase()) && !_contact.hasMatch(answer);
}
