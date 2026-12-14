import 'package:flutter/widgets.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';

/// One scroll that shows either ambiente (Perfil): each keeps where it was
/// left. Its child takes the scroll from here (a vertical list without a
/// controller of its own does). Nothing is rebuilt: on a change of
/// ambiente the place left is noted and the other's taken back, once the
/// new content is laid out.
class AmbienteScrollMemory extends StatefulWidget {
  const AmbienteScrollMemory({super.key, required this.child});
  final Widget child;

  @override
  State<AmbienteScrollMemory> createState() => _AmbienteScrollMemoryState();
}

class _AmbienteScrollMemoryState extends State<AmbienteScrollMemory> {
  final _scroll = ScrollController();
  final _left = <Ambiente, double>{};
  Ambiente? _at;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final now = AmbientScope.of(context);
    final was = _at;
    _at = now;
    if (was == null || was == now) return;
    if (_scroll.hasClients) _left[was] = _scroll.offset;
    final back = _left[now] ?? 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final p = _scroll.position;
      if ((p.pixels - back).abs() < 1) return;
      // Within what the new content holds; a list longer than laid out yet
      // grows to it as it lays out.
      _scroll.jumpTo(back.clamp(p.minScrollExtent, double.infinity));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      PrimaryScrollController(controller: _scroll, child: widget.child);
}
