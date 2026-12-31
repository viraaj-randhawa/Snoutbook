import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// Calls whose texts nobody sees: keys, logs, developer errors, the server's
/// names for things.
const _unseenCalls = {
  'Key', 'ValueKey', 'PageStorageKey', 'RegExp', 'DateFormat', '_format', 'MethodChannel', 'EventChannel',
  'RouteSettings', 'debugPrint', 'reportFailure', 'unknownAuthFailure', 'assert',
  'StateError', 'ArgumentError', 'UnsupportedError', 'UnimplementedError', 'FormatException',
  'fromEnvironment', 'parse', 'from', 'select', 'rpc', 'eq', 'order',
  'contains', 'startsWith', 'endsWith', 'replaceAll', 'replaceFirst', 'split', 'indexOf',
};

/// Arguments nobody sees.
const _unseenArguments = {'seed', 'fontFamily', 'debugLabel', 'origin', 'scheme'};

/// Where even one word is shown or read aloud.
const _shownCalls = {'Text', 'TextSpan', 'FieldName'};
const _shownArguments = {
  'label', 'labels', 'title', 'subtitle', 'header', 'message', 'text', 'body', 'detail',
  'hint', 'hintText', 'labelText', 'helperText', 'errorText', 'tooltip', 'barrierLabel',
  'semanticLabel', 'semanticsLabel', 'question', 'stamp', 'meta', 'onText', 'offText',
};

/// A hole in a text (`$name`).
const hole = '{}';

/// The texts in [source] that a person could see or hear, each once, with
/// `{}` for its holes. It errs on the side of finding too much: what is not
/// for people goes on the list in not_for_people.txt.
Set<String> visibleTexts(String source) {
  final finder = _Finder();
  parseString(content: source, throwIfDiagnostics: false).unit.accept(finder);
  return finder.found;
}

/// Variables outside functions that hold a text of the app: they keep it in the
/// language it was first read in when the person changes to another.
Set<String> frozenTexts(String source) {
  final finder = _FrozenFinder();
  parseString(content: source, throwIfDiagnostics: false).unit.accept(finder);
  return finder.found;
}

class _FrozenFinder extends RecursiveAstVisitor<void> {
  final found = <String>{};
  String? _variable;

  @override
  void visitTopLevelVariableDeclaration(TopLevelVariableDeclaration node) => _enter(node.variables);
  @override
  void visitFieldDeclaration(FieldDeclaration node) => _enter(node.fields);

  void _enter(VariableDeclarationList list) {
    for (final v in list.variables) {
      _variable = v.name.lexeme;
      v.initializer?.accept(this);
      _variable = null;
    }
  }

  // Read again at every call.
  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == 'l10n' && _variable != null) found.add(_variable!);
  }
}

class _Finder extends RecursiveAstVisitor<void> {
  final found = <String>{};

  @override
  void visitAdjacentStrings(AdjacentStrings node) => _look(node);
  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) => _look(node);
  @override
  void visitStringInterpolation(StringInterpolation node) => _look(node);

  // Paths, not texts.
  @override
  void visitImportDirective(ImportDirective node) {}
  @override
  void visitExportDirective(ExportDirective node) {}
  @override
  void visitPartDirective(PartDirective node) {}

  // What the text is compared with, or looked up by.
  @override
  void visitConstantPattern(ConstantPattern node) {}
  @override
  void visitIndexExpression(IndexExpression node) {
    node.target?.accept(this);
    if (node.index is! StringLiteral) node.index.accept(this);
  }

  @override
  void visitMapLiteralEntry(MapLiteralEntry node) {
    if (node.key is! StringLiteral) node.key.accept(this);
    node.value.accept(this);
  }

  // For logs.
  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.name.lexeme != 'toString') super.visitMethodDeclaration(node);
  }

  void _look(StringLiteral node) {
    final text = _textOf(node);
    final place = _placeOf(node);
    if (place != _Place.unseen && (_reads(text) || (place == _Place.shown && _hasLetters(text)))) {
      found.add(text);
    }
    _holesOf(node).forEach((e) => e.accept(this));
  }
}

String _textOf(StringLiteral node) => switch (node) {
      AdjacentStrings(:final strings) => strings.map(_textOf).join(),
      SimpleStringLiteral(:final value) => value,
      StringInterpolation(:final elements) =>
        elements.map((e) => e is InterpolationString ? e.value : hole).join(),
    };

Iterable<Expression> _holesOf(StringLiteral node) => switch (node) {
      AdjacentStrings(:final strings) => strings.expand(_holesOf),
      StringInterpolation(:final elements) =>
        elements.whereType<InterpolationExpression>().map((e) => e.expression),
      _ => const [],
    };

/// Words with a space between them, one word written like a label, or any
/// text in another script.
bool _reads(String text) {
  if (!_hasLetters(text) || _columns.hasMatch(text)) return false;
  final t = text.replaceAll(hole, 'X');
  return RegExp(r'\p{L}\P{L}*\s\P{L}*\p{L}', unicode: true).hasMatch(t) ||
      RegExp(r"^\P{L}*(\p{Lu}{2,}|\p{Lu}\p{Ll}+([-'’]\p{L}+)*)\P{L}*$", unicode: true).hasMatch(text) ||
      RegExp(r'\d\s+\p{L}{2}|\p{L}{2}\s+\d', unicode: true).hasMatch(text) ||
      RegExp(r'[\u0900-\u0DFF]').hasMatch(text);
}

/// Columns of a table: `dog_id, seen_at`, `{}, dogs!inner(status)`.
final _columns = RegExp(r'^(?=.*[_!])[a-z0-9_{}!()]+(, [a-z0-9_{}!()]+)+$');

/// Two letters together, outside the holes.
bool _hasLetters(String text) =>
    RegExp(r'\p{L}{2}', unicode: true).hasMatch(text.replaceAll(hole, ' '));

enum _Place { shown, unseen, unknown }

_Place _placeOf(StringLiteral literal) {
  AstNode node = literal;
  while (true) {
    final parent = node.parent;
    switch (parent) {
      case BinaryExpression(:final operator)
          when operator.type == TokenType.EQ_EQ || operator.type == TokenType.BANG_EQ:
        return _Place.unseen;
      case ConditionalExpression() ||
            ParenthesizedExpression() ||
            BinaryExpression() ||
            SwitchExpressionCase() ||
            SwitchExpression() ||
            ListLiteral() ||
            IfElement() ||
            ForElement() ||
            InterpolationExpression() ||
            StringInterpolation() ||
            AdjacentStrings() ||
            MapLiteralEntry() ||
            SetOrMapLiteral():
        node = parent!;
      case NamedExpression(:final name):
        final argument = name.label.name;
        if (_unseenArguments.contains(argument)) return _Place.unseen;
        if (_shownArguments.contains(argument)) return _Place.shown;
        return _unseenCalls.contains(_callOf(parent.parent)) ? _Place.unseen : _Place.unknown;
      case ArgumentList():
        final call = _callOf(parent);
        if (_unseenCalls.contains(call)) return _Place.unseen;
        return _shownCalls.contains(call) ? _Place.shown : _Place.unknown;
      case AssertStatement() || AssertInitializer():
        return _Place.unseen;
      default:
        return _Place.unknown;
    }
  }
}

/// The name of what [arguments] is given to: `Text`, `debugPrint`.
String? _callOf(AstNode? arguments) => switch (arguments?.parent) {
      MethodInvocation(:final methodName, :final target)
          // Text.rich, ArgumentError.value
          when target is SimpleIdentifier && RegExp('^[A-Z]').hasMatch(target.name) =>
        methodName.name == 'fromEnvironment' ? 'fromEnvironment' : target.name,
      MethodInvocation(:final methodName) => methodName.name,
      InstanceCreationExpression(:final constructorName) =>
        constructorName.name?.name == 'fromEnvironment'
            ? 'fromEnvironment'
            // Without types, `ArgumentError.value` reads as an import prefix.
            : constructorName.type.importPrefix?.name.lexeme ?? constructorName.type.name.lexeme,
      _ => null,
    };
