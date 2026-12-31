import 'dart:typed_data';

import 'pack.dart';

/// 内置的 3 个第三方示例游戏（OffScript 脚本），用于演示导入格式与脚本能力。
/// App 的“第三方游戏”页面可一键安装示例包；也是测试的固定素材。
const String kSampleCatch = r'''
// 接苹果 —— OffScript 示例 1（触摸/拖动移动篮子）
double px = 180;
double ax = 180;
double ay = -30;
double spd = 160;
double boost = 0;
int score = 0;

void placeApple() {
  ax = rand(26, W - 26);
  ay = -30;
}

void init() {
  px = W / 2;
  boost = 0;
  score = 0;
  placeApple();
}

void update(double dt) {
  boost = boost + dt * 14;
  spd = 160 + boost;
  ay = ay + spd * dt;
  if (ay > H - 86 && abs(ax - px) < 46) {
    score = score + 1;
    placeApple();
  } else if (ay > H + 30) {
    placeApple();
    if (score > 0) score = score - 1;
  }
}

void draw(Canvas g) {
  double w = g.width;
  double h = g.height;
  g.clear(0xFF0B1220);
  // 地面
  g.rect(0, h - 56, w, 56, 0xFF13233B);
  // 篮子
  g.rect(px - 44, h - 86, 88, 16, 0xFF38BDF8, 8);
  g.rect(px - 36, h - 72, 72, 14, 0xFF0EA5E9, 6);
  // 苹果
  g.emoji("🍎", ax, ay, 34);
  // 文字
  g.text("得分 " + str(score), 14, h - 30, 16, 0xFFFFFFFF);
  g.text("触摸或拖动屏幕移动篮子", w / 2, 26, 13, 0xFF94A3B8, 1);
}

void onTap(double x, double y) {
  px = x;
}

void onDrag(double x, double y, double dx, double dy) {
  px = x;
}
''';

const String kSampleBreakout = r'''
// 打砖块 —— OffScript 示例 2（列表、循环、碰撞）
List bricks = [];
double bx = 180;
double by = 300;
double vx = 150;
double vy = -190;
double px = 180;
double pw = 92;
int score = 0;
int lives = 3;

void buildBricks() {
  bricks = [];
  for (var r = 0; r < 4; r++) {
    for (var c = 0; c < 6; c++) {
      bricks.add([16 + c * 52, 54 + r * 28, 1]);
    }
  }
}

void resetBall() {
  bx = px;
  by = H - 150;
  vx = rand(-160, 160);
  if (abs(vx) < 70) vx = 120;
  vy = -190;
}

void init() {
  px = W / 2;
  pw = min(110, W / 3);
  score = 0;
  lives = 3;
  buildBricks();
  resetBall();
}

void update(double dt) {
  bx = bx + vx * dt;
  by = by + vy * dt;
  if (bx < 10) { bx = 10; vx = -vx; }
  if (bx > W - 10) { bx = W - 10; vx = -vx; }
  if (by < 10) { by = 10; vy = -vy; }

  // 挡板
  double py = H - 40;
  if (by > py - 10 && by < py + 16 && bx > px - pw / 2 - 8 && bx < px + pw / 2 + 8 && vy > 0) {
    vy = -abs(vy);
    vx = vx + (bx - px) * 3.2;
  }

  // 砖块
  var alive = 0;
  for (var i = 0; i < bricks.length; i++) {
    var b = bricks[i];
    if (b[2] == 1) {
      alive = alive + 1;
      if (bx > b[0] - 8 && bx < b[0] + 48 && by > b[1] - 8 && by < b[1] + 24) {
        b[2] = 0;
        vy = -vy;
        score = score + 10;
      }
    }
  }
  if (alive == 0) {
    finish("全部击碎！得分 " + str(score));
    return;
  }

  // 掉落
  if (by > H + 20) {
    lives = lives - 1;
    if (lives <= 0) {
      finish("得分 " + str(score));
      return;
    }
    resetBall();
  }
}

void draw(Canvas g) {
  double w = g.width;
  double h = g.height;
  g.clear(0xFF0B1220);
  List cols = [0xFFF87171, 0xFFFBBF24, 0xFF34D399, 0xFF60A5FA];
  for (var i = 0; i < bricks.length; i++) {
    var b = bricks[i];
    if (b[2] == 1) {
      int row = round((b[1] - 54) / 28);
      g.rect(b[0], b[1], 48, 22, cols[row], 6);
    }
  }
  g.rect(px - pw / 2, h - 42, pw, 12, 0xFF38BDF8, 6);
  g.circle(bx, by, 8, 0xFFFFFFFF);
  g.text("得分 " + str(score), 14, 26, 15, 0xFFFFFFFF);
  g.text("生命 " + str(lives), w - 14, 26, 15, 0xFF94A3B8, 2);
}

void onTap(double x, double y) {
  px = x;
}

void onDrag(double x, double y, double dx, double dy) {
  px = x;
}
''';

const String kSampleJumper = r'''
// 跳跃小鸟 —— OffScript 示例 3（点击跳跃躲避柱子）
double y = 200;
double vy = 0;
double t = 0;
double gap = 150;
List pipes = [];
int score = 0;
bool dead = false;

void init() {
  y = H / 2;
  vy = 0;
  t = 0;
  score = 0;
  dead = false;
  pipes = [];
  pipes.add([W + 40, rand(80, H - 280)]);
}

void update(double dt) {
  if (dead) return;
  t = t + dt;
  vy = vy + 1150 * dt;
  y = y + vy * dt;
  if (y < 18) { y = 18; vy = 0; }
  if (y > H - 18) { y = H - 18; vy = 0; }

  for (var i = 0; i < pipes.length; i++) {
    var p = pipes[i];
    p[0] = p[0] - 150 * dt;
    if (p[0] < -60) {
      p[0] = W + 40;
      p[1] = rand(80, H - 280);
    }
    // 碰撞检测（鸟在 x = 70）
    if (70 + 14 > p[0] && 70 - 14 < p[0] + 52) {
      if (y - 14 < p[1] + gap || y + 14 > p[1] + gap + 150) {
        dead = true;
        finish("得分 " + str(score));
        return;
      }
    }
    if (p[0] + 52 < 70 - 14 && p.length < 4) {
      p.add(1);
      score = score + 1;
    }
  }
}

void draw(Canvas g) {
  double w = g.width;
  double h = g.height;
  g.clear(0xFF0E7490);
  g.rect(0, h - 32, w, 32, 0xFF164E63);
  for (var i = 0; i < pipes.length; i++) {
    var p = pipes[i];
    g.rect(p[0], 0, 52, p[1], 0xFF22C55E, 6);
    g.rect(p[0], p[1] + gap, 52, h - p[1] - gap, 0xFF22C55E, 6);
  }
  g.emoji("🐤", 70, y, 30);
  g.text("得分 " + str(score), w / 2, 30, 22, 0xFFFFFFFF, 1);
  if (t < 2 && !dead) {
    g.text("点击屏幕跳跃", w / 2, h / 2, 18, 0xFFFFFFFF, 1);
  }
}

void onTap(double x, double y) {
  if (!dead) vy = -380;
}
''';

List<ThirdPartyGame> sampleGames({int now = 0}) => [
      ThirdPartyGame(
        id: 'tp_catch_apple',
        name: '接苹果',
        icon: '🍎',
        desc: '第三方示例：拖动篮子接住落下的苹果',
        author: 'OffPlay 示例',
        source: kSampleCatch,
        addedAt: now,
      ),
      ThirdPartyGame(
        id: 'tp_breakout',
        name: '打砖块',
        icon: '🧱',
        desc: '第三方示例：弹球击碎所有砖块',
        author: 'OffPlay 示例',
        source: kSampleBreakout,
        addedAt: now,
      ),
      ThirdPartyGame(
        id: 'tp_jumper',
        name: '跳跃小鸟',
        icon: '🐤',
        desc: '第三方示例：点击跳跃穿过柱子',
        author: 'OffPlay 示例',
        source: kSampleJumper,
        addedAt: now,
      ),
    ];

Uint8List buildSamplePack({int now = 0}) =>
    encodePack(sampleGames(now: now), packName: 'OffPlay 示例游戏', exportedBy: 'OffPlay $kPackAppVersion');
