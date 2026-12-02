part of 'figma_widgets.dart';

class _PassageLookupText extends StatefulWidget {
  const _PassageLookupText({
    required this.passage,
    required this.buildText,
    required this.onLookup,
  });

  final String passage;
  final Widget Function(Key, TextRange?) buildText;
  final Future<void> Function(BuildContext, TextRange) onLookup;

  @override
  State<_PassageLookupText> createState() => _PassageLookupTextState();
}

class _PassageLookupTextState extends State<_PassageLookupText> {
  final ContextualSelectionController _selectionController =
      ContextualSelectionController();

  @override
  void dispose() {
    _selectionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerCancel: (_) {
      if (_selectionController.cancelSelection() && mounted) {
        setState(() {});
      }
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (details) {
        if (_selectionController.startSelection(
              context,
              widget.passage,
              details,
            ) &&
            mounted) {
          setState(() {});
        }
      },
      onLongPressMoveUpdate: (details) {
        if (_selectionController.updateSelection(
              context,
              widget.passage,
              details,
            ) &&
            mounted) {
          setState(() {});
        }
      },
      onLongPressCancel: () {
        if (_selectionController.cancelSelection() && mounted) {
          setState(() {});
        }
      },
      onLongPressEnd: (_) async {
        await _selectionController.finishSelection(
          context,
          widget.passage,
          (range) => widget.onLookup(context, range),
        );
        if (mounted) {
          setState(() {});
        }
      },
      child: widget.buildText(
        _selectionController.textKey,
        _selectionController.selection,
      ),
    ),
  );
}
