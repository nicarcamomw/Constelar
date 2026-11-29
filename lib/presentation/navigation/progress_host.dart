import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/usurpadores/usurpador.dart';
import '../state/library_providers.dart';
import '../state/seron_providers.dart';
import '../state/sky_providers.dart';
import '../widgets/sky/sky_palette.dart';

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

  @override
  Widget build(BuildContext context) {
    ref.watch(progressKeeperProvider);
    ref.listen(pendingRevealProvider, (_, u) => _reveal(u));
    return SkyThemeScope(theme: ref.watch(skyThemeProvider), child: widget.child);
  }
}
