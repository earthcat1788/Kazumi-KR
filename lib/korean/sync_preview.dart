import 'package:flutter/material.dart';

/// Only one surface owns the visible captions, including during dismissal.
class SyncPreview {
  final _showing = ValueNotifier(false);

  Widget inPlayer(Widget caption) => ValueListenableBuilder<bool>(
    valueListenable: _showing,
    child: caption,
    builder: (_, active, child) => active ? const SizedBox.shrink() : child!,
  );

  Future<void> show(BuildContext context, Widget caption, Widget controls) async {
    if (_showing.value) return;
    _showing.value = true;
    ModalRoute<dynamic>? route;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: false,
        barrierColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        elevation: 0,
        builder: (ctx) {
          route = ModalRoute.of(ctx);
          return LayoutBuilder(builder: (context, bounds) {
            return Column(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(
                  width: (bounds.maxWidth - 24).clamp(0.0, double.infinity).toDouble(),
                  child: caption,
                )),
              )),
              Material(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: bounds.maxHeight * .65),
                  child: SafeArea(top: false, child: SingleChildScrollView(child: controls)),
                ),
              ),
            ]);
          });
        },
      );
      await route?.completed;
    } finally {
      _showing.value = false;
    }
  }
}
