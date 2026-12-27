
import 'package:flutter/material.dart';

class RoomReactionLayer extends StatefulWidget {
  final Widget avatar;
  final bool isSpeaking;
  final String? reaction;
  final double size;

  const RoomReactionLayer({
    super.key,
    required this.avatar,
    required this.isSpeaking,
    this.reaction,
    this.size = 48,
  });

  @override
  State<RoomReactionLayer> createState() =>
      _RoomReactionLayerState();
}

class _RoomReactionLayerState extends State<RoomReactionLayer>
    with TickerProviderStateMixin {
  late final AnimationController _signalController;
  late final AnimationController _reactionController;

  @override
  void initState() {
    super.initState();

    _signalController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _reactionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    if (widget.isSpeaking) {
      _signalController.repeat();
    }

    if (widget.reaction != null) {
      _reactionController.forward();
    }
  }

  @override
  void didUpdateWidget(RoomReactionLayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isSpeaking && !_signalController.isAnimating) {
      _signalController.repeat();
    } else if (!widget.isSpeaking &&
        _signalController.isAnimating) {
      _signalController.stop();
      _signalController.value = 0;
    }

    if (widget.reaction != oldWidget.reaction &&
        widget.reaction != null) {
      _reactionController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _signalController.dispose();
    _reactionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size + 30,
      height: widget.size + 30,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (widget.isSpeaking)
            AnimatedBuilder(
              animation: _signalController,
              builder: (context, child) {
                final value = _signalController.value;
                return Container(
                  width: widget.size + 10 + value * 20,
                  height: widget.size + 10 + value * 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF39FF88)
                          .withOpacity(1 - value),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF39FF88)
                            .withOpacity(0.45 * (1 - value)),
                        blurRadius: 12,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                );
              },
            ),
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.isSpeaking
                    ? const Color(0xFF39FF88)
                    : Colors.white70,
                width: widget.isSpeaking ? 2.5 : 1.2,
              ),
              boxShadow: widget.isSpeaking
                  ? const [
                      BoxShadow(
                        color: Color(0xAA39FF88),
                        blurRadius: 13,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: ClipOval(child: widget.avatar),
          ),
          if (widget.reaction != null)
            Positioned(
              right: -13,
              top: -13,
              child: AnimatedBuilder(
                animation: _reactionController,
                builder: (context, child) {
                  final scale = Curves.elasticOut.transform(
                    _reactionController.value,
                  );
                  return Transform.scale(
                    scale: scale,
                    child: Text(
                      widget.reaction!,
                      style: const TextStyle(
                        fontSize: 30,
                        shadows: [
                          Shadow(
                            color: Colors.black87,
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
