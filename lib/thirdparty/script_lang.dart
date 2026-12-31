import 'dart:math' as math;

/// OffScript：OffPlay 第三方小游戏的脚本语言。
/// 语法与内置游戏使用的 Dart 保持一致（Dart 子集）：`var/void` 声明、函数、
/// `if/else`、`while`、`for`、`return`、列表、字符串插值以外的常规表达式等。
/// 由本文件中的解释器在运行时执行，因此第三方无需重新编译 App 即可增加游戏。
class ScriptError implements Exception {
  final String message;
  ScriptError(this.message);
  @override
  String toString() => message;
}

// ============================================================
// 词法分析
// ============================================================
enum _T { ident, number, string, op, eof }

class _Tok {
  final _T t;
  final String s;
  final double n;
  final int pos;
  const _Tok(this.t, this.s, {this.n = 0, this.pos = 0});
  @override
  String toString() => '[$s]';
}

const List<String> _twoCharOps = ['==', '!=', '<=', '>=', '&&', '||', '+=', '-=', '*=', '/=', '++', '--'];
const String _oneCharOps = '+-*/%<>!=(){}[],;.?:';

class _Lexer {
  final String src;
  int i = 0;
  _Lexer(this.src);

  List<_Tok> tokenize() {
    final out = <_Tok>[];
    final n = src.length;
    while (i < n) {
      final c = src[i];
      if (c == ' ' || c == '\n' || c == '\r' || c == '\t') {
        i++;
        continue;
      }
      // 注释
      if (c == '/' && i + 1 < n && src[i + 1] == '/') {
        while (i < n && src[i] != '\n') {
          i++;
        }
        continue;
      }
      if (c == '/' && i + 1 < n && src[i + 1] == '*') {
        i += 2;
        while (i + 1 < n && !(src[i] == '*' && src[i + 1] == '/')) {
          i++;
        }
        i += 2;
        continue;
      }
      // 字符串
      if (c == '"' || c == "'") {
        final start = i;
        final q = c;
        i++;
        final sb = StringBuffer();
        var closed = false;
        while (i < n) {
          final ch = src[i];
          if (ch == q) {
            i++;
            closed = true;
            break;
          }
          if (ch == '\\' && i + 1 < n) {
            i++;
            final e = src[i];
            switch (e) {
              case 'n':
                sb.write('\n');
                break;
              case 't':
                sb.write('\t');
                break;
              case 'r':
                sb.write('\r');
                break;
              default:
                sb.write(e);
            }
            i++;
            continue;
          }
          sb.write(ch);
          i++;
        }
        if (!closed) throw ScriptError('第 $start 个字符：字符串没有闭合');
        out.add(_Tok(_T.string, sb.toString(), pos: start));
        continue;
      }
      // 数字
      if (_isDigit(c)) {
        final start = i;
        if (c == '0' && i + 1 < n && (src[i + 1] == 'x' || src[i + 1] == 'X')) {
          i += 2;
          final hs = i;
          while (i < n && _isHex(src[i])) {
            i++;
          }
          final v = int.tryParse(src.substring(hs, i), radix: 16);
          if (v == null) throw ScriptError('第 $start 个字符：非法的十六进制数');
          out.add(_Tok(_T.number, src.substring(start, i), n: v.toDouble(), pos: start));
          continue;
        }
        while (i < n && _isDigit(src[i])) {
          i++;
        }
        if (i < n && src[i] == '.' && i + 1 < n && _isDigit(src[i + 1])) {
          i++;
          while (i < n && _isDigit(src[i])) {
            i++;
          }
        }
        out.add(_Tok(_T.number, src.substring(start, i), n: double.parse(src.substring(start, i)), pos: start));
        continue;
      }
      // 标识符
      if (_isAlpha(c)) {
        final start = i;
        while (i < n && (_isAlpha(src[i]) || _isDigit(src[i]))) {
          i++;
        }
        out.add(_Tok(_T.ident, src.substring(start, i), pos: start));
        continue;
      }
      // 运算符
      if (i + 1 < n) {
        final two = src.substring(i, i + 2);
        if (_twoCharOps.contains(two)) {
          out.add(_Tok(_T.op, two, pos: i));
          i += 2;
          continue;
        }
      }
      if (_oneCharOps.contains(c)) {
        out.add(_Tok(_T.op, c, pos: i));
        i++;
        continue;
      }
      throw ScriptError('第 $i 个字符：无法识别的符号 "$c"');
    }
    out.add(const _Tok(_T.eof, '<结束>'));
    return out;
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
  static bool _isAlpha(String c) {
    final u = c.codeUnitAt(0);
    return (u >= 65 && u <= 90) || (u >= 97 && u <= 122) || u == 95 || u == 36;
  }

  static bool _isHex(String c) {
    final u = c.codeUnitAt(0);
    return _isDigit(c) || (u >= 65 && u <= 70) || (u >= 97 && u <= 102);
  }
}

// ============================================================
// 语法树
// ============================================================
abstract class _Expr {
  Object? eval(ScriptVm vm, _Env env);
}

abstract class _Stmt {
  void exec(ScriptVm vm, _Env env);
}

class _Lit extends _Expr {
  final Object? v;
  _Lit(this.v);
  @override
  Object? eval(ScriptVm vm, _Env env) => v;
}

class _Var extends _Expr {
  final String name;
  _Var(this.name);
  @override
  Object? eval(ScriptVm vm, _Env env) => vm._lookup(env, name);
}

class _ListLit extends _Expr {
  final List<_Expr> items;
  _ListLit(this.items);
  @override
  Object? eval(ScriptVm vm, _Env env) => <Object?>[for (final e in items) e.eval(vm, env)];
}

class _Unary extends _Expr {
  final String op;
  final _Expr e;
  _Unary(this.op, this.e);
  @override
  Object? eval(ScriptVm vm, _Env env) {
    if (op == '-') return -vm.numOf(e.eval(vm, env));
    if (op == '!') {
      final v = e.eval(vm, env);
      if (v is! bool) throw ScriptError('! 只能用于 bool');
      return !v;
    }
    throw ScriptError('未知的一元运算符 $op');
  }
}

class _Binary extends _Expr {
  final String op;
  final _Expr a, b;
  _Binary(this.op, this.a, this.b);
  @override
  Object? eval(ScriptVm vm, _Env env) {
    if (op == '&&') {
      final av = a.eval(vm, env);
      if (av is! bool) throw ScriptError('&& 只能用于 bool');
      if (!av) return false;
      final bv = b.eval(vm, env);
      if (bv is! bool) throw ScriptError('&& 只能用于 bool');
      return bv;
    }
    if (op == '||') {
      final av = a.eval(vm, env);
      if (av is! bool) throw ScriptError('|| 只能用于 bool');
      if (av) return true;
      final bv = b.eval(vm, env);
      if (bv is! bool) throw ScriptError('|| 只能用于 bool');
      return bv;
    }
    final av = a.eval(vm, env);
    final bv = b.eval(vm, env);
    switch (op) {
      case '+':
        if (av is String || bv is String) return '${vm.display(av)}${vm.display(bv)}';
        return vm.numOf(av) + vm.numOf(bv);
      case '-':
        return vm.numOf(av) - vm.numOf(bv);
      case '*':
        return vm.numOf(av) * vm.numOf(bv);
      case '/':
        final d = vm.numOf(bv);
        if (d == 0) throw ScriptError('除数不能为 0');
        return vm.numOf(av) / d;
      case '%':
        return vm.numOf(av) % vm.numOf(bv);
      case '==':
        return _eq(av, bv);
      case '!=':
        return !_eq(av, bv);
      case '<':
        return _cmp(vm, av, bv) < 0;
      case '<=':
        return _cmp(vm, av, bv) <= 0;
      case '>':
        return _cmp(vm, av, bv) > 0;
      case '>=':
        return _cmp(vm, av, bv) >= 0;
    }
    throw ScriptError('未知运算符 $op');
  }

  static bool _eq(Object? a, Object? b) {
    if (a is num && b is num) return a == b;
    return a == b;
  }

  static int _cmp(ScriptVm vm, Object? a, Object? b) {
    if (a is String && b is String) return a.compareTo(b);
    return vm.numOf(a).compareTo(vm.numOf(b));
  }
}

class _Ternary extends _Expr {
  final _Expr c, a, b;
  _Ternary(this.c, this.a, this.b);
  @override
  Object? eval(ScriptVm vm, _Env env) {
    final cv = c.eval(vm, env);
    if (cv is! bool) throw ScriptError('? : 的条件必须是 bool');
    return cv ? a.eval(vm, env) : b.eval(vm, env);
  }
}

class _Index extends _Expr {
  final _Expr obj, idx;
  _Index(this.obj, this.idx);
  @override
  Object? eval(ScriptVm vm, _Env env) {
    final o = obj.eval(vm, env);
    final i = idx.eval(vm, env);
    if (o is List) {
      final ii = vm.numOf(i).toInt();
      if (ii < 0 || ii >= o.length) throw ScriptError('列表下标越界：$ii（长度 ${o.length}）');
      return o[ii];
    }
    if (o is String) {
      final ii = vm.numOf(i).toInt();
      if (ii < 0 || ii >= o.length) throw ScriptError('字符串下标越界：$ii');
      return o[ii];
    }
    throw ScriptError('该值不支持下标访问');
  }
}

class _Member extends _Expr {
  final _Expr obj;
  final String name;
  _Member(this.obj, this.name);
  @override
  Object? eval(ScriptVm vm, _Env env) {
    final o = obj.eval(vm, env);
    return vm.getMember(o, name);
  }
}

class _Call extends _Expr {
  final _Expr callee;
  final List<_Expr> args;
  _Call(this.callee, this.args);
  @override
  Object? eval(ScriptVm vm, _Env env) {
    final c = callee;
    if (c is _Member) {
      final o = c.obj.eval(vm, env);
      final argv = [for (final a in args) a.eval(vm, env)];
      return vm.callMember(o, c.name, argv);
    }
    final f = c.eval(vm, env);
    final argv = [for (final a in args) a.eval(vm, env)];
    return vm.callValue(f, argv);
  }
}

class _Assign extends _Expr {
  final _Expr target;
  final String op; // = += -= *= /=
  final _Expr value;
  _Assign(this.target, this.op, this.value);
  @override
  Object? eval(ScriptVm vm, _Env env) {
    final rhs = value.eval(vm, env);
    Object? nv;
    if (op != '=') {
      final cur = target.eval(vm, env);
      final bop = op.substring(0, 1);
      nv = _Binary(bop, _Lit(cur), _Lit(rhs)).eval(vm, env);
    } else {
      nv = rhs;
    }
    final t = target;
    if (t is _Var) {
      vm._assign(env, t.name, nv);
      return nv;
    }
    if (t is _Index) {
      final o = t.obj.eval(vm, env);
      final i = vm.numOf(t.idx.eval(vm, env)).toInt();
      if (o is List) {
        if (i < 0 || i >= o.length) throw ScriptError('列表下标越界：$i（长度 ${o.length}）');
        o[i] = nv;
        return nv;
      }
      throw ScriptError('该值不支持下标赋值');
    }
    if (t is _Member) {
      final o = t.obj.eval(vm, env);
      vm.setMember(o, t.name, nv);
      return nv;
    }
    throw ScriptError('无法赋值的表达式');
  }
}

class _Postfix extends _Expr {
  final String name;
  final String op;
  _Postfix(this.name, this.op);
  @override
  Object? eval(ScriptVm vm, _Env env) {
    final cur = vm.numOf(vm._lookup(env, name));
    vm._assign(env, name, cur + (op == '++' ? 1 : -1));
    return cur;
  }
}

// ---------------- 语句 ----------------
class _Empty extends _Stmt {
  @override
  void exec(ScriptVm vm, _Env env) {}
}

class _ExprStmt extends _Stmt {
  final _Expr e;
  _ExprStmt(this.e);
  @override
  void exec(ScriptVm vm, _Env env) {
    e.eval(vm, env);
  }
}

class _VarDecl extends _Stmt {
  final String name;
  final _Expr? init;
  _VarDecl(this.name, this.init);
  @override
  void exec(ScriptVm vm, _Env env) {
    env.declare(name, init?.eval(vm, env));
  }
}

class _Block extends _Stmt {
  final List<_Stmt> list;
  _Block(this.list);
  @override
  void exec(ScriptVm vm, _Env env) {
    final inner = _Env(env);
    for (final s in list) {
      s.exec(vm, inner);
    }
  }
}

class _If extends _Stmt {
  final _Expr cond;
  final _Stmt thenS;
  final _Stmt? elseS;
  _If(this.cond, this.thenS, this.elseS);
  @override
  void exec(ScriptVm vm, _Env env) {
    final c = cond.eval(vm, env);
    if (c is! bool) throw ScriptError('if 的条件必须是 bool');
    if (c) {
      thenS.exec(vm, env);
    } else {
      elseS?.exec(vm, env);
    }
  }
}

class _While extends _Stmt {
  final _Expr cond;
  final _Stmt body;
  _While(this.cond, this.body);
  @override
  void exec(ScriptVm vm, _Env env) {
    var guard = 0;
    while (true) {
      final c = cond.eval(vm, env);
      if (c is! bool) throw ScriptError('while 的条件必须是 bool');
      if (!c) break;
      if (++guard > 2000000) throw ScriptError('循环次数过多（疑似死循环）');
      try {
        body.exec(vm, env);
      } on _Brk {
        break;
      } on _Cont {
        continue;
      }
    }
  }
}

class _For extends _Stmt {
  final _Stmt? initS;
  final _Expr? cond;
  final _Stmt? stepS;
  final _Stmt body;
  _For(this.initS, this.cond, this.stepS, this.body);
  @override
  void exec(ScriptVm vm, _Env env) {
    final inner = _Env(env);
    initS?.exec(vm, inner);
    var guard = 0;
    while (true) {
      final c = cond?.eval(vm, inner);
      if (c != null && c is! bool) throw ScriptError('for 的条件必须是 bool');
      if (c == false) break;
      if (++guard > 2000000) throw ScriptError('循环次数过多（疑似死循环）');
      try {
        body.exec(vm, inner);
      } on _Brk {
        break;
      } on _Cont {
        // continue 时也执行 step
      }
      stepS?.exec(vm, inner);
    }
  }
}

class _ForIn extends _Stmt {
  final String name;
  final _Expr iterable;
  final _Stmt body;
  _ForIn(this.name, this.iterable, this.body);
  @override
  void exec(ScriptVm vm, _Env env) {
    final o = iterable.eval(vm, env);
    List<Object?> items;
    if (o is List) {
      items = List<Object?>.of(o);
    } else if (o is String) {
      items = [for (final r in o.runes) String.fromCharCode(r)];
    } else {
      throw ScriptError('for-in 只能遍历列表或字符串');
    }
    for (final it in items) {
      final inner = _Env(env);
      inner.declare(name, it);
      try {
        body.exec(vm, inner);
      } on _Brk {
        break;
      } on _Cont {
        continue;
      }
    }
  }
}

class _Return extends _Stmt {
  final _Expr? e;
  _Return(this.e);
  @override
  void exec(ScriptVm vm, _Env env) => throw _Ret(e?.eval(vm, env));
}

class _Break extends _Stmt {
  @override
  void exec(ScriptVm vm, _Env env) => throw _Brk();
}

class _Continue extends _Stmt {
  @override
  void exec(ScriptVm vm, _Env env) => throw _Cont();
}

class _FuncDecl extends _Stmt {
  final String name;
  final List<String> params;
  final _Block body;
  _FuncDecl(this.name, this.params, this.body);
  @override
  void exec(ScriptVm vm, _Env env) {}
}

class _Brk implements Exception {}
class _Cont implements Exception {}

class _Ret implements Exception {
  final Object? v;
  _Ret(this.v);
}

// ============================================================
// 语法分析
// ============================================================
class _Parser {
  final List<_Tok> toks;
  int p = 0;
  _Parser(this.toks);

  _Tok get cur => toks[p];
  bool isOp(String s) => cur.t == _T.op && cur.s == s;
  bool isKw(String s) => cur.t == _T.ident && cur.s == s;
  bool eatOp(String s) {
    if (isOp(s)) {
      p++;
      return true;
    }
    return false;
  }

  bool eatKw(String s) {
    if (isKw(s)) {
      p++;
      return true;
    }
    return false;
  }

  _Tok expectOp(String s) {
    if (!isOp(s)) throw ScriptError('语法错误：此处应为 "$s"，实际是 "${cur.s}"');
    return toks[p++];
  }

  String expectIdent() {
    if (cur.t != _T.ident) throw ScriptError('语法错误：此处应为标识符，实际是 "${cur.s}"');
    return toks[p++].s;
  }

  List<_Stmt> parseProgram() {
    final out = <_Stmt>[];
    while (cur.t != _T.eof) {
      out.add(parseStmt());
    }
    return out;
  }

  static const Set<String> typeWords = {'var', 'int', 'double', 'num', 'String', 'bool', 'void', 'dynamic', 'List', 'Map', 'Canvas'};

  _Stmt parseStmt() {
    if (isOp(';')) {
      p++;
      return _Empty();
    }
    if (isOp('{')) return parseBlock();
    if (isKw('if')) return parseIf();
    if (isKw('while')) return parseWhile();
    if (isKw('for')) return parseFor();
    if (isKw('return')) {
      p++;
      if (eatOp(';')) return _Return(null);
      final e = parseExpr();
      expectOp(';');
      return _Return(e);
    }
    if (isKw('break')) {
      p++;
      expectOp(';');
      return _Break();
    }
    if (isKw('continue')) {
      p++;
      expectOp(';');
      return _Continue();
    }
    // 函数声明 / 变量声明：以类型词开头，或 "标识符 标识符"（如 Future<void> 不支持，简单类型可省略）
    if (cur.t == _T.ident && typeWords.contains(cur.s)) {
      final word = toks[p++].s;
      if (word == 'void') {
        final name = expectIdent();
        final params = parseParams();
        final body = parseBlock();
        return _FuncDecl(name, params, body);
      }
      if (cur.t == _T.ident) {
        final name = toks[p++].s;
        if (isOp('(')) {
          final params = parseParams();
          final body = parseBlock();
          return _FuncDecl(name, params, body);
        }
        _Expr? init;
        if (eatOp('=')) init = parseExpr();
        expectOp(';');
        return _VarDecl(name, init);
      }
      throw ScriptError('语法错误：类型 "${cur.s}" 后应跟变量或函数名');
    }
    // 语句以标识符开头且为 "name(" 或 "name.xxx(" 形式 → 函数调用/表达式
    final e = parseExpr();
    expectOp(';');
    return _ExprStmt(e);
  }

  List<String> parseParams() {
    expectOp('(');
    final out = <String>[];
    if (!isOp(')')) {
      while (true) {
        // 允许带类型：double x / Canvas g / 自定义类型名
        if (cur.t == _T.ident && p + 1 < toks.length && toks[p + 1].t == _T.ident) {
          p++;
        }
        out.add(expectIdent());
        if (!eatOp(',')) break;
      }
    }
    expectOp(')');
    return out;
  }

  _Block parseBlock() {
    expectOp('{');
    final list = <_Stmt>[];
    while (!isOp('}')) {
      if (cur.t == _T.eof) throw ScriptError('语法错误：缺少 "}"');
      list.add(parseStmt());
    }
    expectOp('}');
    return _Block(list);
  }

  _Stmt parseIf() {
    p++; // if
    expectOp('(');
    final c = parseExpr();
    expectOp(')');
    final t = parseStmt();
    _Stmt? e;
    if (eatKw('else')) e = parseStmt();
    return _If(c, t, e);
  }

  _Stmt parseWhile() {
    p++;
    expectOp('(');
    final c = parseExpr();
    expectOp(')');
    final b = parseStmt();
    return _While(c, b);
  }

  _Stmt parseFor() {
    p++; // for
    expectOp('(');
    // for (var x in list)
    final save = p;
    if (cur.t == _T.ident && (typeWords.contains(cur.s) || toks.length > p + 2)) {
      // 尝试匹配 for-in： [type] ident in expr )
      var q = p;
      if (typeWords.contains(toks[q].s) && q + 1 < toks.length && toks[q + 1].t == _T.ident) q++;
      if (q + 1 < toks.length && toks[q].t == _T.ident && toks[q + 1].t == _T.ident && toks[q + 1].s == 'in') {
        final name = toks[q].s;
        p = q + 2;
        final it = parseExpr();
        expectOp(')');
        final body = parseStmt();
        return _ForIn(name, it, body);
      }
    }
    p = save;
    _Stmt? initS;
    if (!isOp(';')) {
      if (cur.t == _T.ident && typeWords.contains(cur.s)) {
        final w = toks[p++].s;
        if (w == 'void') throw ScriptError('for 初始化不能声明函数');
        final name = expectIdent();
        _Expr? init;
        if (eatOp('=')) init = parseExpr();
        initS = _VarDecl(name, init);
      } else {
        initS = _ExprStmt(parseExpr());
      }
    }
    expectOp(';');
    _Expr? cond;
    if (!isOp(';')) cond = parseExpr();
    expectOp(';');
    _Stmt? step;
    if (!isOp(')')) {
      if (cur.t == _T.ident && toks.length > p + 1 && toks[p + 1].t == _T.op && (toks[p + 1].s == '++' || toks[p + 1].s == '--')) {
        final n = toks[p].s;
        final o = toks[p + 1].s;
        p += 2;
        step = _ExprStmt(_Postfix(n, o));
      } else {
        step = _ExprStmt(parseExpr());
      }
    }
    expectOp(')');
    final body = parseStmt();
    return _For(initS, cond, step, body);
  }

  // ---------------- 表达式（优先级递增） ----------------
  _Expr parseExpr() => parseAssign();

  _Expr parseAssign() {
    final left = parseTernary();
    if (cur.t == _T.op && const ['=', '+=', '-=', '*=', '/='].contains(cur.s)) {
      final op = toks[p++].s;
      final right = parseAssign();
      return _Assign(left, op, right);
    }
    return left;
  }

  _Expr parseTernary() {
    final c = parseOr();
    if (eatOp('?')) {
      final a = parseAssign();
      expectOp(':');
      final b = parseAssign();
      return _Ternary(c, a, b);
    }
    return c;
  }

  _Expr parseOr() {
    var l = parseAnd();
    while (isOp('||')) {
      p++;
      l = _Binary('||', l, parseAnd());
    }
    return l;
  }

  _Expr parseAnd() {
    var l = parseEq();
    while (isOp('&&')) {
      p++;
      l = _Binary('&&', l, parseEq());
    }
    return l;
  }

  _Expr parseEq() {
    var l = parseRel();
    while (isOp('==') || isOp('!=')) {
      final op = toks[p++].s;
      l = _Binary(op, l, parseRel());
    }
    return l;
  }

  _Expr parseRel() {
    var l = parseAdd();
    while (isOp('<') || isOp('<=') || isOp('>') || isOp('>=')) {
      final op = toks[p++].s;
      l = _Binary(op, l, parseAdd());
    }
    return l;
  }

  _Expr parseAdd() {
    var l = parseMul();
    while (isOp('+') || isOp('-')) {
      final op = toks[p++].s;
      l = _Binary(op, l, parseMul());
    }
    return l;
  }

  _Expr parseMul() {
    var l = parseUnary();
    while (isOp('*') || isOp('/') || isOp('%')) {
      final op = toks[p++].s;
      l = _Binary(op, l, parseUnary());
    }
    return l;
  }

  _Expr parseUnary() {
    if (isOp('-') || isOp('!')) {
      final op = toks[p++].s;
      return _Unary(op, parseUnary());
    }
    return parsePostfix();
  }

  _Expr parsePostfix() {
    _Expr e = parsePrimary();
    while (true) {
      if (isOp('.')) {
        p++;
        final name = expectIdent();
        e = _Member(e, name);
      } else if (isOp('[')) {
        p++;
        final idx = parseExpr();
        expectOp(']');
        e = _Index(e, idx);
      } else if (isOp('(')) {
        p++;
        final args = <_Expr>[];
        if (!isOp(')')) {
          while (true) {
            args.add(parseExpr());
            if (!eatOp(',')) break;
          }
        }
        expectOp(')');
        e = _Call(e, args);
      } else if (isOp('++') || isOp('--')) {
        final op = toks[p++].s;
        if (e is _Var) {
          e = _Postfix(e.name, op);
        } else {
          throw ScriptError('++/-- 只能用于变量');
        }
      } else {
        break;
      }
    }
    return e;
  }

  _Expr parsePrimary() {
    final t = cur;
    if (t.t == _T.number) {
      p++;
      return _Lit(t.n);
    }
    if (t.t == _T.string) {
      p++;
      return _Lit(t.s);
    }
    if (t.t == _T.ident) {
      if (t.s == 'true') {
        p++;
        return _Lit(true);
      }
      if (t.s == 'false') {
        p++;
        return _Lit(false);
      }
      if (t.s == 'null') {
        p++;
        return _Lit(null);
      }
      p++;
      return _Var(t.s);
    }
    if (isOp('(')) {
      p++;
      final e = parseExpr();
      expectOp(')');
      return e;
    }
    if (isOp('[')) {
      p++;
      final items = <_Expr>[];
      if (!isOp(']')) {
        while (true) {
          items.add(parseExpr());
          if (!eatOp(',')) break;
        }
      }
      expectOp(']');
      return _ListLit(items);
    }
    throw ScriptError('语法错误：无法解析 "${t.s}"（位置 ${t.pos}）');
  }
}

// ============================================================
// 运行环境
// ============================================================
class _Env {
  final _Env? parent;
  final Map<String, Object?> v = {};
  _Env(this.parent);
  bool has(String name) => v.containsKey(name) || (parent?.has(name) ?? false);
  void declare(String name, Object? val) => v[name] = val;
  Object? get(String name) {
    if (v.containsKey(name)) return v[name];
    if (parent != null) return parent!.get(name);
    throw ScriptError('未定义的变量：$name');
  }

  void set(String name, Object? val) {
    if (v.containsKey(name)) {
      v[name] = val;
      return;
    }
    if (parent != null) {
      parent!.set(name, val);
      return;
    }
    v[name] = val;
  }
}

class _UserFunc {
  final String name;
  final List<String> params;
  final _Block body;
  _UserFunc(this.name, this.params, this.body);
}

class _NativeFn {
  final String name;
  final Object? Function(List<Object?> args) fn;
  _NativeFn(this.name, this.fn);
}

class Boundary {
  final double w, h;
  const Boundary(this.w, this.h);
}

/// 脚本能拿到的绘图对象（由 ScriptGame 在每帧传入真正的 Canvas 实现）。
abstract class ScriptCanvas {
  double get width;
  double get height;
  void clear(int color);
  void rect(double x, double y, double w, double h, int color, double radius);
  void circle(double x, double y, double r, int color);
  void line(double x1, double y1, double x2, double y2, int color, double stroke);
  void text(String s, double x, double y, double size, int color, int align);
  void emoji(String e, double x, double y, double size);
}

class ScriptVm {
  final Map<String, _UserFunc> _funcs = {};
  final _Env _globals = _Env(null);
  final Map<String, Object?> _builtins = {};
  final math.Random _rnd;
  double W = 360, H = 640;
  void Function(String? msg)? onFinish;
  int _depth = 0;

  ScriptVm({int seed = 0}) : _rnd = math.Random(seed) {
    _registerBuiltins();
  }

  /// 全局变量（供宿主读取 score 等）。
  Map<String, Object?> get globals => _globals.v;

  void setCanvasSize(double w, double h) {
    W = w;
    H = h;
    _globals.v['W'] = w;
    _globals.v['H'] = h;
  }

  /// 解析并执行顶层代码、注册函数。
  void load(String source) {
    final toks = _Lexer(source).tokenize();
    final prog = _Parser(toks).parseProgram();
    for (final s in prog) {
      if (s is _FuncDecl) _funcs[s.name] = _UserFunc(s.name, s.params, s.body);
    }
    _globals.v['W'] = W;
    _globals.v['H'] = H;
    for (final s in prog) {
      if (s is _FuncDecl) continue;
      _exec(s, _globals);
    }
  }

  bool hasFunction(String name) => _funcs.containsKey(name);

  /// 调用脚本里的钩子函数；不存在返回 false。
  bool callHook(String name, List<Object?> args) {
    final f = _funcs[name];
    if (f == null) return false;
    _callUser(f, args);
    return true;
  }

  // ---------------- 内部执行 ----------------
  void _exec(_Stmt s, _Env env) {
    try {
      s.exec(this, env);
    } on _Ret {
      // 顶层 return 忽略
    } on _Brk {
      throw ScriptError('break 只能用在循环里');
    } on _Cont {
      throw ScriptError('continue 只能用在循环里');
    }
  }

  Object? _callUser(_UserFunc f, List<Object?> args) {
    if (_depth >= 160) {
      // 注意：这里不能重置 _depth，否则 finally 里的 _depth-- 会把它减成负数，递归上限形同虚设
      throw ScriptError('函数递归层数过深（>160）');
    }
    _depth++;
    try {
      final env = _Env(_globals);
      for (var i = 0; i < f.params.length; i++) {
        env.declare(f.params[i], i < args.length ? args[i] : null);
      }
      try {
        for (final s in f.body.list) {
          s.exec(this, env);
        }
      } on _Ret catch (r) {
        return r.v;
      }
      return null;
    } finally {
      _depth--;
    }
  }

  Object? _lookup(_Env env, String name) {
    if (env.has(name)) return env.get(name);
    if (_builtins.containsKey(name)) return _builtins[name];
    if (_funcs.containsKey(name)) return _NativeFn(name, (a) => _callUser(_funcs[name]!, a));
    throw ScriptError('未定义的变量或函数：$name');
  }

  void _assign(_Env env, String name, Object? val) {
    if (!env.has(name)) throw ScriptError('未定义的变量：$name（请先用 var 声明）');
    env.set(name, val);
  }

  double numOf(Object? v) {
    if (v is num) return v.toDouble();
    throw ScriptError('需要数字，但得到：${display(v)}');
  }

  String display(Object? v) {
    if (v == null) return 'null';
    if (v is num) {
      if (v.isFinite && v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
      return v.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    if (v is List) return '[${v.map(display).join(', ')}]';
    return v.toString();
  }

  Object? callValue(Object? f, List<Object?> args) {
    if (f is _NativeFn) return f.fn(args);
    throw ScriptError('这不是一个可调用的函数');
  }

  Object? getMember(Object? o, String name) {
    if (o is ScriptCanvas) {
      if (name == 'width') return o.width;
      if (name == 'height') return o.height;
      return _NativeFn(name, (a) => _canvasCall(o, name, a));
    }
    if (o is List) {
      if (name == 'length') return o.length.toDouble();
      if (name == 'isEmpty') return o.isEmpty;
      return _NativeFn(name, (a) => _listCall(o, name, a));
    }
    if (o is String) {
      if (name == 'length') return o.length.toDouble();
      if (name == 'isEmpty') return o.isEmpty;
      return _NativeFn(name, (a) => _stringCall(o, name, a));
    }
    throw ScriptError('无法读取属性 "$name"');
  }

  void setMember(Object? o, String name, Object? v) {
    if (o is ScriptCanvas) throw ScriptError('不能修改绘图对象的属性 "$name"');
    throw ScriptError('无法设置属性 "$name"');
  }

  Object? callMember(Object? o, String name, List<Object?> args) {
    if (o is ScriptCanvas) return _canvasCall(o, name, args);
    if (o is List) return _listCall(o, name, args);
    if (o is String) return _stringCall(o, name, args);
    throw ScriptError('该值没有方法 "$name"');
  }

  Object? _canvasCall(ScriptCanvas g, String m, List<Object?> a) {
    double n(int i, [double? def]) {
      if (i < a.length) return numOf(a[i]);
      if (def != null) return def;
      throw ScriptError('$m() 缺少第 ${i + 1} 个参数');
    }

    switch (m) {
      case 'clear':
        g.clear(n(0).toInt());
        return null;
      case 'rect':
        g.rect(n(0), n(1), n(2), n(3), n(4).toInt(), a.length > 5 ? n(5) : 0);
        return null;
      case 'circle':
        g.circle(n(0), n(1), n(2), n(3).toInt());
        return null;
      case 'line':
        g.line(n(0), n(1), n(2), n(3), n(4).toInt(), a.length > 5 ? n(5) : 2);
        return null;
      case 'text':
        g.text(display(a.isNotEmpty ? a[0] : ''), n(1), n(2), n(3), n(4).toInt(), a.length > 5 ? n(5).toInt() : 0);
        return null;
      case 'emoji':
        g.emoji(display(a.isNotEmpty ? a[0] : ''), n(1), n(2), n(3));
        return null;
      case 'rand':
        return numOf(a.isEmpty ? 0 : a[0]) + _rnd.nextDouble() * (numOf(a.length > 1 ? a[1] : 1) - numOf(a.isEmpty ? 0 : a[0]));
    }
    throw ScriptError('绘图对象没有方法 "$m"');
  }

  Object? _listCall(List<Object?> l, String m, List<Object?> a) {
    switch (m) {
      case 'add':
        l.add(a.isEmpty ? null : a[0]);
        return null;
      case 'removeAt':
        final i = numOf(a[0]).toInt();
        if (i < 0 || i >= l.length) throw ScriptError('removeAt 下标越界：$i');
        return l.removeAt(i);
      case 'remove':
        l.remove(a[0]);
        return null;
      case 'clear':
        l.clear();
        return null;
      case 'contains':
        return l.contains(a[0]);
      case 'indexOf':
        return l.indexOf(a[0]).toDouble();
      case 'insert':
        l.insert(numOf(a[0]).toInt(), a[1]);
        return null;
      case 'join':
        return l.map(display).join(a.isEmpty ? '' : display(a[0]));
    }
    throw ScriptError('列表没有方法 "$m"');
  }

  Object? _stringCall(String s, String m, List<Object?> a) {
    switch (m) {
      case 'toUpperCase':
        return s.toUpperCase();
      case 'toLowerCase':
        return s.toLowerCase();
      case 'substring':
        final st = numOf(a[0]).toInt();
        return a.length > 1 ? s.substring(st, numOf(a[1]).toInt()) : s.substring(st);
      case 'contains':
        return s.contains(display(a[0]));
      case 'split':
        return s.split(display(a[0]));
      case 'trim':
        return s.trim();
    }
    throw ScriptError('字符串没有方法 "$m"');
  }

  void _registerBuiltins() {
    _builtins['pi'] = math.pi;
    _builtins['print'] = _NativeFn('print', (a) => null);
    _builtins['str'] = _NativeFn('str', (a) => display(a.isEmpty ? null : a[0]));
    _builtins['int'] = _NativeFn('int', (a) => numOf(a[0]).toInt().toDouble());
    _builtins['len'] = _NativeFn('len', (a) {
      final v = a.isEmpty ? null : a[0];
      if (v is List) return v.length.toDouble();
      if (v is String) return v.length.toDouble();
      throw ScriptError('len() 只支持列表和字符串');
    });
    _builtins['rand'] = _NativeFn('rand', (a) {
      final lo = a.isEmpty ? 0.0 : numOf(a[0]);
      final hi = a.length > 1 ? numOf(a[1]) : 1.0;
      return lo + _rnd.nextDouble() * (hi - lo);
    });
    _builtins['randInt'] = _NativeFn('randInt', (a) {
      final lo = numOf(a[0]).toInt();
      final hi = numOf(a[1]).toInt();
      if (hi < lo) throw ScriptError('randInt(a, b) 要求 a <= b');
      return (lo + _rnd.nextInt(hi - lo + 1)).toDouble();
    });
    _builtins['abs'] = _NativeFn('abs', (a) => numOf(a[0]).abs());
    _builtins['sin'] = _NativeFn('sin', (a) => math.sin(numOf(a[0])));
    _builtins['cos'] = _NativeFn('cos', (a) => math.cos(numOf(a[0])));
    _builtins['tan'] = _NativeFn('tan', (a) => math.tan(numOf(a[0])));
    _builtins['atan2'] = _NativeFn('atan2', (a) => math.atan2(numOf(a[0]), numOf(a[1])));
    _builtins['sqrt'] = _NativeFn('sqrt', (a) {
      final v = numOf(a[0]);
      if (v < 0) throw ScriptError('sqrt() 不能对负数开方');
      return math.sqrt(v);
    });
    _builtins['pow'] = _NativeFn('pow', (a) => math.pow(numOf(a[0]), numOf(a[1])).toDouble());
    _builtins['floor'] = _NativeFn('floor', (a) => numOf(a[0]).floor().toDouble());
    _builtins['ceil'] = _NativeFn('ceil', (a) => numOf(a[0]).ceil().toDouble());
    _builtins['round'] = _NativeFn('round', (a) => numOf(a[0]).round().toDouble());
    _builtins['min'] = _NativeFn('min', (a) => math.min(numOf(a[0]), numOf(a[1])));
    _builtins['max'] = _NativeFn('max', (a) => math.max(numOf(a[0]), numOf(a[1])));
    _builtins['finish'] = _NativeFn('finish', (a) {
      onFinish?.call(a.isEmpty ? null : display(a[0]));
      return null;
    });
  }
}
