import 'package:flutter/material.dart';

import '../datos/multijugador/multiplayer_client.dart';
import 'tema_mesa.dart';
import 'widgets/estrella_elo.dart';

class SalonDeLaFama extends StatefulWidget {
  const SalonDeLaFama({
    required this.client,
    required this.currentUserId,
    super.key,
  });

  final MultiplayerClient client;
  final String currentUserId;

  @override
  State<SalonDeLaFama> createState() => _SalonDeLaFamaState();
}

class _SalonDeLaFamaState extends State<SalonDeLaFama> {
  RankingSnapshot? _ranking;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final ranking = await widget.client.ranking();
      if (mounted) setState(() => _ranking = ranking);
    } on MultiplayerApiException catch (error) {
      if (mounted) setState(() => _error = error.userMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ranking = _ranking;
    return AlertDialog(
      title: const Text('Salón de la Fama'),
      content: SizedBox(
        width: 420,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.6,
          ),
          child: _loading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              : _error != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                )
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (ranking!.top.isEmpty)
                        const Text(
                          'Todavía no hay jugadores en el ranking.',
                          textAlign: TextAlign.center,
                        ),
                      for (final player in ranking.top) _row(player),
                      if (ranking.currentPlayer == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'Juega tu primera partida para aparecer en el ranking.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      else if (ranking.currentPlayer!.position > 10) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            '⋮',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 24),
                          ),
                        ),
                        _row(ranking.currentPlayer!),
                      ],
                    ],
                  ),
                ),
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh),
          label: const Text('Actualizar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }

  Widget _row(RankingPlayer player) {
    final isCurrent = player.id == widget.currentUserId;
    final medal = switch (player.position) {
      1 => (const Color(0xFFC28A35), 'Oro'),
      2 => (const Color(0xFF808B96), 'Plata'),
      3 => (const Color(0xFFAA6538), 'Bronce'),
      _ => null,
    };
    return Card(
      key: ValueKey('ranking-player-${player.id}'),
      color: isCurrent ? const Color(0xFFE7F2DF) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '${player.position}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (medal != null)
              Tooltip(
                message: medal.$2,
                child: Icon(Icons.emoji_events, color: medal.$1, size: 20),
              )
            else
              const SizedBox(width: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          player.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (isCurrent) ...[
                        const SizedBox(width: 4),
                        const Text(
                          'Tú',
                          style: TextStyle(
                            color: TemaMesa.verde,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text('${player.games} partidas'),
                ],
              ),
            ),
            const SizedBox(width: 8),
            EstrellaElo(elo: player.rating, size: 60, decimales: 0),
          ],
        ),
      ),
    );
  }
}
