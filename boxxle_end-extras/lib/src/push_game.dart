import 'stage_state.dart';

class PushGame {
  late int _stage;
  late int step;
  late StageState state;

  PushGame({int stage = 1, this.step = 0}) {
    _stage = stage;
    state = StageState(stage: stage);
  }

  int get stage => _stage;

  bool get isFinalStage => state.getStageCount() == stage;

  void draw() {
    // for (var splitStageState in state.splitStageStateList) {
    //   print(splitStageState);
    // }
  }

  void update(String input) {
    changeState(input);
    draw();
  }

  bool changeState(String input) {
    step++;
    return state.changeState(input);
  }

  void nextStage() {
    _stage++;
    step = 0;
    state.changeStage(_stage);
  }

  void redoCurrentStage() {
    step = 0;
    state.changeStage(_stage);
  }
}
