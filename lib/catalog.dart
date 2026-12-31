import 'package:material_ui/material_ui.dart';
import 'games/suika.dart';
import 'games/tetris.dart';
import 'games/runner.dart';
import 'games/runner2.dart';
import 'games/puzzle.dart';
import 'games/snake.dart';
import 'games/match.dart';
import 'games/bubble.dart';
import 'games/board.dart';
import 'games/cards.dart';
import 'games/arcade.dart';
import 'games/arcade2.dart';
import 'games/arcade3.dart';
import 'games/think.dart';
import 'games/extra.dart';
import 'games/twoplayer_arcade.dart';
import 'games/twoplayer_board.dart';
import 'thirdparty/pack.dart';
import 'thirdparty/script_game.dart';

class GameEntry {
  final String id;
  final String name;
  final String cat;
  final String icon;
  final String desc;
  final Widget Function() build;
  /// 是否为双人同屏游戏（仅在双人模式中显示）
  final bool twoP;
  const GameEntry(this.id, this.name, this.cat, this.icon, this.build, {this.desc = '', this.twoP = false});
}

final List<GameEntry> kGames = [
  // ---------- 合成大作战 ----------
  for (final c in kSuikaConfigs) GameEntry(c.id, c.name, '合成', _suikaIcon(c.chain.last), () => SuikaGame(c), desc: '相同图标相撞合成升级'),
  // ---------- 跑酷 ----------
  for (final c in kTrexConfigs) GameEntry(c.id, c.name, '跑酷', c.skin == 'ninja' ? '🥷' : '🦖', () => TrexGame(c), desc: '无尽跑酷，越跑越快'),
  for (final c in kFlappyConfigs) GameEntry(c.id, c.name, '跑酷', c.bird == '🚀' ? '🚀' : '🐤', () => FlappyGame(c), desc: '点击拍打穿过管道'),
  GameEntry('doodle', '像素跳跳', '跑酷', '⬆️', () => DoodleGame(), desc: '向上跳跃永不停歇'),
  GameEntry('lane_roller', '翻滚小球', '跑酷', '⚽', () => LaneRunnerGame(), desc: '三轨道躲避障碍'),
  // ---------- 俄罗斯方块 ----------
  for (final c in kTetrisConfigs) GameEntry(c.id, c.name, '方块', '🧱', () => TetrisGame(c), desc: '经典消行俄罗斯方块'),
  // ---------- 2048 ----------
  for (final c in k2048Configs) GameEntry(c.id, c.name, '方块', '🔢', () => Game2048(c), desc: '滑动合并相同数字'),
  // ---------- 扫雷 ----------
  for (final c in kMineConfigs) GameEntry(c.id, c.name, '益智', '💣', () => MinesweeperGame(c), desc: '推理布雷位置'),
  // ---------- 滑块拼图 ----------
  for (final c in kSlideConfigs) GameEntry(c.id, c.name, '益智', '🔀', () => SlidingPuzzle(c), desc: '数字华容道'),
  // ---------- 关灯 ----------
  GameEntry('lightsout', '关灯', '益智', '💡', () => const LightsGame('lightsout', '关灯', 4), desc: '点亮思维，熄灭所有灯'),
  GameEntry('lightsout_big', '关灯·5×5', '益智', '🔆', () => const LightsGame('lightsout_big', '关灯 5×5', 5), desc: '更大棋盘更难解'),
  // ---------- 贪吃蛇 ----------
  for (final c in kSnakeConfigs) GameEntry(c.id, c.name, '街机', '🐍', () => SnakeGame(c), desc: '经典贪吃蛇玩法'),
  // ---------- 消消乐 ----------
  for (final c in kMatch3Configs) GameEntry(c.id, c.name, '消消乐', '💠', () => Match3Game(c), desc: '三消玩法'),
  for (final c in kMemoryConfigs) GameEntry(c.id, c.name, '消消乐', '🃏', () => MemoryGame(c), desc: '翻牌记忆配对'),
  GameEntry('block_blast', '方块爆破', '消消乐', '💥', () => BlockBlastGame(), desc: '点击同色方块群爆破'),
  GameEntry('bubble', '泡泡龙', '消消乐', '🫧', () => const BubbleGame(BubbleCfg('bubble', '泡泡龙', ['🔴', '🟡', '🔵', '🟢', '🟣', '🟠'])), desc: '瞄准发射消除泡泡'),
  for (final c in kBubbleConfigs.skip(1)) GameEntry(c.id, c.name, '消消乐', '🫧', () => BubbleGame(c), desc: '泡泡龙进阶版'),
  GameEntry('lianliankan', '连连看', '消消乐', '🔗', () => LianLianKanGame(), desc: '两拐以内连通消除'),
  GameEntry('water_sort', '倒水排序', '消消乐', '🧪', () => WaterSortGame(), desc: '把同色水倒在一起'),
  // ---------- 棋牌 ----------
  GameEntry('tictactoe', '井字棋', '棋牌', '❌', () => const TicTacToeGame('tictactoe', '井字棋', randomRate: 0.45), desc: '人机三子棋·休闲难度'),
  GameEntry('tictactoe_master', '井字棋·大师', '棋牌', '⭕', () => const TicTacToeGame('tictactoe_master', '井字棋·大师', hard: true), desc: '电脑不会犯错，最多平局'),
  GameEntry('gomoku', '五子棋', '棋牌', '⚫', () => const GomokuGame('gomoku', '五子棋'), desc: '15×15 人机五子棋'),
  GameEntry('gomoku_pro', '五子棋·困难', '棋牌', '⚪', () => const GomokuGame('gomoku_pro', '五子棋·困难', pro: true), desc: '电脑会算两步的硬核版'),
  GameEntry('othello', '黑白棋', '棋牌', '⚫', () => OthelloGame(), desc: '夹子翻转吃子'),
  GameEntry('connect4', '四子棋', '棋牌', '🔴', () => Connect4Game(), desc: '重力落子连成四子'),
  GameEntry('checkers', '跳棋', '棋牌', '♟️', () => CheckersGame(), desc: '西洋跳棋人机对战'),
  GameEntry('klondike', '纸牌接龙', '棋牌', '🂡', () => KlondikeGame(), desc: '经典 Klondike 纸牌'),
  GameEntry('spider', '蜘蛛纸牌', '棋牌', '🕷️', () => SpiderGame(), desc: '单花色蜘蛛纸牌'),
  // ---------- 街机 ----------
  for (final c in kBreakoutConfigs) GameEntry(c.id, c.name, '街机', '🧱', () => BreakoutGame(c), desc: '打砖块经典玩法'),
  GameEntry('asteroids', '陨石躲避', '街机', '☄️', () => AsteroidsGame(), desc: '躲开坠落的陨石'),
  GameEntry('invaders', '太空侵略者', '街机', '👾', () => InvadersGame(), desc: '经典外星人射击'),
  GameEntry('plane', '飞机大战', '街机', '✈️', () => PlaneGame(), desc: '弹幕躲避自动开火'),
  GameEntry('pong', '单人乒乓球', '街机', '🏓', () => PongGame(), desc: '对战电脑球拍'),
  GameEntry('pinball', '弹珠台', '街机', '🎯', () => PinballGame(), desc: '挡板弹珠台'),
  GameEntry('tanks', '坦克大战', '街机', '⚔️', () => TanksGame(), desc: '拖动坦克移动、点击开炮，消灭来犯敌军'),
  GameEntry('pacman', '吃豆人', '街机', '🟡', () => PacmanGame(), desc: '经典吃豆人迷宫'),
  GameEntry('whack', '打地鼠', '休闲', '🐹', () => const WhackGame('whack', '打地鼠'), desc: '30 秒敲地鼠'),
  GameEntry('whack_fast', '极速打地鼠', '休闲', '🔨', () => const WhackGame('whack_fast', '极速打地鼠', fast: true), desc: '地鼠更快更多'),
  GameEntry('fruit_slice', '切水果', '休闲', '🍉', () => SliceGame(), desc: '划过切开水果别碰炸弹'),
  GameEntry('stack', '方块堆叠', '休闲', '🏗️', () => StackGame(), desc: '把方块叠得更高'),
  GameEntry('piano_tiles', '别踩白块', '休闲', '🎹', () => PianoTilesGame(), desc: '按节奏点击黑块'),
  GameEntry('balloon', '打气球', '休闲', '🎈', () => BalloonGame(), desc: '刺破气球别点炸弹'),
  GameEntry('basketball', '投篮', '休闲', '🏀', () => BasketballGame(), desc: '拖动拉弓投篮'),
  GameEntry('golf', '高尔夫', '休闲', '⛳', () => GolfGame(), desc: '一杆进洞'),
  GameEntry('knife', '飞刀', '休闲', '🔪', () => KnifeGame(), desc: '扎旋转木桩'),
  GameEntry('dodger', '躲避小球', '休闲', '🔴', () => DodgerGame(), desc: '满屏红球生存挑战'),
  GameEntry('collector', '接金币', '休闲', '🪙', () => CollectorGame(), desc: '接住金币躲开炸弹'),
  GameEntry('archery', '射箭', '休闲', '🏹', () => ArcheryGame(), desc: '拉弓射移动靶'),
  GameEntry('angry', '弹弓小鸟', '休闲', '🐦', () => AngryGame(), desc: '弹弓打绿猪'),
  GameEntry('balance', '平衡球', '休闲', '🟦', () => BalanceGame(), desc: '倾斜木板别掉球'),
  GameEntry('jump_jump', '跳一跳', '休闲', '🧍', () => JumpJumpGame(), desc: '蓄力跳到下一个方块'),
  // ---------- 益智 ----------
  for (final c in kSudokuConfigs) GameEntry(c.id, c.name, '益智', '🧩', () => SudokuGame(c), desc: '经典数独'),
  for (final c in kSokobanConfigs) GameEntry(c.id, c.name, '益智', '📦', () => SokobanGame(c), desc: '推箱子经典关卡'),
  GameEntry('klotski', '华容道', '益智', '🀄', () => KlotskiGame(), desc: '滑块解谜·横刀立马'),
  GameEntry('hanoi', '汉诺塔', '益智', '🗼', () => HanoiGame(), desc: '递归经典·5 层圆盘'),
  GameEntry('make24', '算 24 点', '益智', '🧮', () => Make24Game(), desc: '四个数算出 24'),
  GameEntry('guess_number', '猜数字', '益智', '🎲', () => GuessNumberGame(), desc: '1~100 猜数字'),
  GameEntry('simon', '记忆序列', '益智', '🎵', () => SimonGame(), desc: '记住亮灯顺序'),
  GameEntry('maze', '迷宫逃生', '益智', '🌀', () => MazeGame(), desc: '随机生成迷宫'),
  GameEntry('pipe', '接水管', '益智', '🔧', () => PipeGame(), desc: '旋转连通所有水管'),
  GameEntry('nonogram', '数织', '益智', '🎨', () => NonogramGame(), desc: '行列提示填格子'),
  GameEntry('nim', '取石子游戏', '益智', '🪨', () => NimGame(), desc: '人机博弈·取石子'),
  GameEntry('color_match', '颜色匹配', '益智', '🌈', () => ColorMatchGame(), desc: '按字体颜色选答案'),
  GameEntry('number_order', '数字排序', '益智', '🔢', () => NumberOrderGame(), desc: '快速按序点数字'),
  GameEntry('math_quiz', '心算挑战', '益智', '➗', () => MathQuizGame(), desc: '60 秒口算竞速'),
  GameEntry('reaction', '反应测试', '益智', '⚡', () => ReactionGame(), desc: '测试你的反应毫秒数'),
];

/// 双人模式：仅包含适合两人在同一台设备上游玩的纯单机小游戏。
final List<GameEntry> kTwoPlayerGames = [
  GameEntry('p2_pong', '双人乒乓球', '对战', '🏓', () => const Pong2Game(), desc: '左右各一人上下滑动球拍，先得 5 分胜', twoP: true),
  GameEntry('p2_hockey', '双人冰球', '对战', '🏒', () => const AirHockey2Game(), desc: '各守一边，拖动球拍对攻', twoP: true),
  GameEntry('p2_snake', '双人贪吃蛇', '对战', '🐍', () => const Snake2Game(), desc: '上半屏 vs 下半屏，吃到苹果更长更安全', twoP: true),
  GameEntry('p2_tank', '双人坦克大战', '对战', '💥', () => const Tank2Game(), desc: '左右半屏各控一辆坦克，自动对轰', twoP: true),
  GameEntry('p2_tetris', '双人俄罗斯方块', '对战', '🧱', () => const Tetris2Game(), desc: '同屏两块场地比拼消行', twoP: true),
  GameEntry('p2_reaction', '双人反应对决', '对战', '⚡', () => const Reaction2Game(), desc: '变绿抢按，抢跑要扣分', twoP: true),
  GameEntry('p2_tug', '双人拔河', '对战', '🪢', () => const Tug2Game(), desc: '疯狂点击把绳子拉过来', twoP: true),
  GameEntry('p2_dodge', '双人躲避球', '对战', '🔴', () => const Dodge2Game(), desc: '躲避红球，三局两胜', twoP: true),
  GameEntry('p2_flappy', '双人像素小鸟', '对战', '🐤', () => const Flappy2Game(), desc: '上下分屏，谁先撞谁输', twoP: true),
  GameEntry('p2_gomoku', '双人五子棋', '棋牌', '⚫', () => const Gomoku2Game(), desc: '15×15 同屏对弈', twoP: true),
  GameEntry('p2_tictactoe', '双人井字棋', '棋牌', '❌', () => const TicTacToe2Game(), desc: '三子连线获胜', twoP: true),
  GameEntry('p2_othello', '双人黑白棋', '棋牌', '⚪', () => const Othello2Game(), desc: '夹子翻转，多子者胜', twoP: true),
  GameEntry('p2_connect4', '双人四子棋', '棋牌', '🔴', () => const Connect4_2Game(), desc: '轮流落子连成四子', twoP: true),
  GameEntry('p2_memory', '双人记忆翻牌', '棋牌', '🃏', () => const Memory2Game(), desc: '轮流翻牌，配对多者胜', twoP: true),
];

String _suikaIcon(String last) => last;

List<String> get kCategories {
  final set = <String>['全部'];
  for (final g in kGames) {
    if (!set.contains(g.cat)) set.add(g.cat);
  }
  return set;
}

List<String> get kTwoPlayerCategories {
  final set = <String>['全部'];
  for (final g in kTwoPlayerGames) {
    if (!set.contains(g.cat)) set.add(g.cat);
  }
  return set;
}

/// 按当前模式返回可选游戏列表。
List<GameEntry> gamesForMode({required bool dual}) => dual ? kTwoPlayerGames : kGames;

List<String> categoriesForMode({required bool dual}) => dual ? kTwoPlayerCategories : kCategories;


/// 第三方导入的游戏入口（仅单人模式显示，归类为「第三方」）。
List<GameEntry> thirdPartyEntries(List<ThirdPartyGame> list) => [
  for (final g in list)
    GameEntry(
      g.id,
      g.name,
      '第三方',
      g.icon.isEmpty ? '🎮' : g.icon,
      () => ScriptGame(g),
      desc: g.desc.isNotEmpty ? g.desc : '第三方游戏${g.author.isNotEmpty ? ' · ${g.author}' : ''}',
    ),
];
