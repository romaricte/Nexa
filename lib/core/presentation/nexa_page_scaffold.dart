import 'package:flutter/material.dart';

import '../../design_system/tokens/nexa_spacing.dart';

class NexaPageScaffold extends StatelessWidget {
  const NexaPageScaffold({
    required this.title,
    required this.body,
    this.actions = const [],
    this.maxContentWidth = 1100,
    super.key,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Padding(padding: NexaSpacing.pagePadding, child: body),
          ),
        ),
      ),
    );
  }
}
