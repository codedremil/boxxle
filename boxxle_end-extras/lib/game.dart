import 'package:flame/components.dart' hide Timer;
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flame_audio/flame_audio.dart';

import 'components/player.dart';
import 'components/crate.dart';

import 'dart:async';
import 'dart:math';

import 'src/push_game.dart';
import 'utility/config.dart';
import 'utility/direction.dart';
import 'utility/object_enum.dart';

class MainGame extends FlameGame with KeyboardEvents, HasGameReference {
  late Function stateCallbackHandler;

  PushGame pushGame = PushGame();
  late Player _player;
  final List<Crate> _crateList = [];
  final List<SpriteComponent> _bgComponentList = [];
  final List<SpriteComponent> _floorSpriteList = [];
  late Map<String, Sprite> _spriteMap;
  late Sprite _floorSprite;
  late JoystickComponent joystick;
  bool joystickCreated = false;
  bool startingJoystickMovement = true;
  bool _loaded = false;

  @override
  Color backgroundColor() => const Color.fromRGBO(89, 106, 108, 1.0);

  @override
  Future<void> onLoad() async {
    if (_loaded) return;
    _loaded = true;
    super.onLoad();

    final blockSprite = await Sprite.load('block.png');
    final goalSprite = await Sprite.load('goal.png');
    _floorSprite = await Sprite.load('floor.png');
    _spriteMap = {'#': blockSprite, '.': goalSprite};

    for (var sound in background_sounds) {
      await FlameAudio.audioCache.load(sound);
    }
    for (var sound in oups_sounds) {
      await FlameAudio.audioCache.load(sound);
    }
    for (var sound in jingle_sounds) {
      await FlameAudio.audioCache.load(sound);
    }
    FlameAudio.bgm.initialize();
    chooseBgMusic();

    await addJoystick();
    await draw();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (joystickCreated) updateJoystick();
  }

  void setCallback(Function fn) => stateCallbackHandler = fn;

  Future<void> draw() async {
    var width = pushGame.state.width;
    for (var y = 0; y < pushGame.state.height; y++) {
      for (var x = 0; x < width; x++) {
        var obj = pushGame.state.objectList[y * width + x];
        renderFloor(x.toDouble(), y.toDouble()); // il y aura un bug d'affichage
        if (obj == Object.wall || obj == Object.goal) {
          renderBackground(
            _spriteMap[obj.displayName],
            x.toDouble(),
            y.toDouble(),
          );
        }
        if (obj == Object.player) initPlayer(x.toDouble(), y.toDouble());
        if (obj == Object.crate) initCrate(x.toDouble(), y.toDouble());
      }
    }

    camera.follow(_player);
  }

  void renderBackground(sprite, double x, double y) {
    final component = SpriteComponent(
      size: Vector2.all(oneBlockSize),
      sprite: sprite,
      position: Vector2(x * oneBlockSize, y * oneBlockSize),
      priority: goalLayer,
    );
    _bgComponentList.add(component);
    world.add(component);
  }

  void renderFloor(double x, double y) {
    final component = SpriteComponent(
      size: Vector2.all(oneBlockSize),
      sprite: _floorSprite,
      position: Vector2(x * oneBlockSize, y * oneBlockSize),
      priority: floorLayer,
    );
    _floorSpriteList.add(component);
    world.add(component);
  }

  void initPlayer(double x, double y) {
    _player = Player();
    _player.position = Vector2(x * oneBlockSize, y * oneBlockSize);
    _player.priority = playerLayer;
    world.add(_player);
  }

  void initCrate(double x, double y) {
    final crate = Crate();
    crate.setPosition(Vector2(x, y));
    crate.position = Vector2(x * oneBlockSize, y * oneBlockSize);
    crate.priority = crateLayer;
    _crateList.add(crate);
    world.add(crate);
  }

  Future<void> addJoystick() async {
    final knobSprite = await Sprite.load('knob.png');
    final joystickSprite = await Sprite.load('joystick.png');

    joystick = JoystickComponent(
      priority: 100,
      knob: SpriteComponent(sprite: knobSprite),
      background: SpriteComponent(sprite: joystickSprite),
      margin: const EdgeInsets.only(left: 32, bottom: 32),
    );

    camera.viewport.add(joystick);
    joystickCreated = true;
  }

  void allReset() {
    world.remove(_player);
    for (var crate in _crateList) {
      world.remove(crate);
    }
    for (var bg in _bgComponentList) {
      world.remove(bg);
    }
    for (var floorSprite in _floorSpriteList) {
      world.remove(floorSprite);
    }
    _crateList.clear();
    _bgComponentList.clear();
    _floorSpriteList.clear();
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    final isKeyDown = event is KeyDownEvent;
    Direction keyDirection = Direction.none;

    if (!isKeyDown || _player.moveCount != 0 || pushGame.state.isClear) {
      return super.onKeyEvent(event, keysPressed);
    }

    keyDirection = getKeyDirection(event);
    bool isMove = pushGame.changeState(keyDirection.name);
    if (isMove) {
      playerMove(isKeyDown, keyDirection);
      if (pushGame.state.isCrateMove) {
        crateMove();
      }
      if (pushGame.state.isClear) {
        var jingle = Random().nextInt(jingle_sounds.length);
        FlameAudio.bgm.stop();
        FlameAudio.play(jingle_sounds[jingle]);
        stateCallbackHandler(pushGame.state.isClear);
        Timer(const Duration(seconds: 3), drawNextStage);
      }
    }
    return super.onKeyEvent(event, keysPressed);
  }

  Direction getKeyDirection(KeyEvent event) {
    Direction keyDirection = Direction.none;
    if (event.logicalKey == LogicalKeyboardKey.keyA ||
        event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      keyDirection = Direction.left;
    } else if (event.logicalKey == LogicalKeyboardKey.keyD ||
        event.logicalKey == LogicalKeyboardKey.arrowRight) {
      keyDirection = Direction.right;
    } else if (event.logicalKey == LogicalKeyboardKey.keyW ||
        event.logicalKey == LogicalKeyboardKey.arrowUp) {
      keyDirection = Direction.up;
    } else if (event.logicalKey == LogicalKeyboardKey.keyS ||
        event.logicalKey == LogicalKeyboardKey.arrowDown) {
      keyDirection = Direction.down;
    }
    return keyDirection;
  }

  void updateJoystick() {
    var keyDirection = Direction.none;

    if (joystick.direction == JoystickDirection.idle ||
        joystick.delta.length < 1) {
      startingJoystickMovement = true;
      return;
    }

    if (!startingJoystickMovement) return;

    switch (joystick.direction) {
      case JoystickDirection.left:
        keyDirection = Direction.left;
        break;
      case JoystickDirection.right:
        keyDirection = Direction.right;
        break;
      case JoystickDirection.up:
        keyDirection = Direction.up;
        break;
      case JoystickDirection.down:
        keyDirection = Direction.down;
        break;
      default:
        break;
    }

    startingJoystickMovement = false;
    if (keyDirection == Direction.none) return;

    // copy of onKeyEvent
    if (_player.moveCount != 0 || pushGame.state.isClear) {
      return;
    }

    bool isMove = pushGame.changeState(keyDirection.name);

    if (isMove) {
      playerMove(true, keyDirection);
      if (pushGame.state.isCrateMove) {
        crateMove();
      }
      if (pushGame.state.isClear) {
        var jingle = Random().nextInt(jingle_sounds.length);
        FlameAudio.bgm.stop();
        FlameAudio.play(jingle_sounds[jingle]);
        stateCallbackHandler(pushGame.state.isClear);
        Timer(const Duration(seconds: 3), drawNextStage);
      }
    }
  }

  void playerMove(bool isKeyDown, Direction keyDirection) {
    if (isKeyDown && keyDirection != Direction.none) {
      _player.direction = keyDirection;
      _player.moveCount = oneBlockSize.toInt();
    } else if (_player.direction == keyDirection) {
      _player.direction = Direction.none;
    }
  }

  void crateMove() {
    final targetCrate = _crateList.firstWhere(
      (crate) => crate.coordinate == pushGame.state.crateMoveBeforeVec,
    );
    targetCrate.move(pushGame.state.crateMoveAfterVec);
    targetCrate.goalCheck(pushGame.state.goalVecList);
  }

  void drawNextStage() {
    chooseBgMusic();

    if (pushGame.isFinalStage) {
      return;
    }
    pushGame.nextStage();
    stateCallbackHandler(pushGame.state.isClear);
    allReset();
    draw();
  }

  void redrawCurrentStage() {
    pushGame.redoCurrentStage();
    stateCallbackHandler(pushGame.state.isClear);
    allReset();
    draw();
  }

  void chooseBgMusic() {
    var sound = Random().nextInt(background_sounds.length);
    FlameAudio.bgm.stop();
    FlameAudio.bgm.play(background_sounds[sound]);
  }
}
