import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/travesias/travesia.dart';
import '../../domain/usurpadores/usurpador.dart';
import '../state/library_providers.dart';
import '../state/seron_providers.dart';
import '../state/sky_providers.dart';
import '../state/travesia_providers.dart';
import '../widgets/glass/glass_controls.dart';
import '../widgets/sky/sky_palette.dart';
import '../../l10n/l10n.dart';

/// Sits above the router, so it's awake on every screen: keeps the Seron
/// ledger and the trophy case in step with the library, and opens the
/// "trofeo ganado" reveal as soon as a Usurpador is earned. Also hands the
/// sky the Controller wears to every screen.
class ProgressHost extends ConsumerStatefulWidget {
  const ProgressHost({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<ProgressHost> createState() => _ProgressHostState();
}

class _ProgressHostState extends ConsumerState<ProgressHost> {
  /// The trophy whose reveal is open; one at a time.
  String? _showing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(ref.read(pendingRevealProvider)));
  }

  void _reveal(Usurpador? u) {
    if (u == null || _showing != null || !mounted) return;
    _showing = u.id;
    ref.read(trophyRepositoryProvider).markSeen(u.id, ref.read(clockProvider)());
    widget.router.push<void>('/trofeo/${u.id}').whenComplete(() {
      _showing = null;
      if (mounted) _reveal(ref.read(pendingRevealProvider));
    });
  }

  /// "Travesía cumplida", once per Travesía.
  void _notice(Travesia? t) {
    if (t == null || !mounted) return;
    ref.read(travesiaRepositoryProvider).markSeen(t.id, ref.read(clockProvider)());
    showGlassSnack(context, context.l.travesiaNotice(context.l.travesiaTitle(t), formatSeron(t.reward)));
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(progressKeeperProvider);
    ref.watch(travesiaKeeperProvider);
    ref.listen(pendingRevealProvider, (_, u) => _reveal(u));
    ref.listen(pendingTravesiaNoticeProvider, (prev, t) {
      if (t?.id != prev?.id) _notice(t);
    });
    return SkyThemeScope(theme: ref.watch(skyThemeProvider), child: widget.child);
  }
}
