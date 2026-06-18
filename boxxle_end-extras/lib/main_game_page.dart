import 'package:flutter/material.dart';
import 'package:flame/game.dart';

import 'game.dart';

class MainGamePage extends StatefulWidget {
  const MainGamePage({super.key});

  @override
  MainGamePageState createState() => MainGamePageState();
}

class MainGamePageState extends State<MainGamePage> {
  MainGame game = MainGame();
  bool _isClear = false;

  @override
  Widget build(BuildContext context) {
    game.setCallback(_changeState);

    return Scaffold(
      body: Stack(
        children: [
          GameWidget(game: game),
          Congratulations(isClear: _isClear),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center, // centers the button
          children: [
            ElevatedButton(
              onPressed: _resetLevel,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green, // 🔹 background color
                foregroundColor: Colors.white, // 🔹 text (and icon) color
              ),
              child: Text("Réessayez"),
            ),
          ],
        ),
      ),
    );
  }

  void _changeState(state) {
    setState(() {
      _isClear = state;
    });
  }

  void _resetLevel() {
    game.redrawCurrentStage();
  }
}

class Congratulations extends StatelessWidget {
  final bool isClear;
  const Congratulations({super.key, required this.isClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: const Alignment(0, -0.6),
      child: Visibility(
        visible: isClear,
        child: Image.asset('assets/images/congratulations.png'),
      ),
    );
  }
}
