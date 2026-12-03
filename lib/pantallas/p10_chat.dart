// PawAlert - Pantalla 10: Chat con otra persona sobre una mascota.
// Los mensajes llegan en tiempo real desde el servidor.
import 'package:flutter/material.dart';

import '../data/paw_store.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'p5_detalle_reporte.dart';

class PantallaChat extends StatefulWidget {
  final String conversationId;
  // Texto sugerido para el primer mensaje.
  final String? draft;

  const PantallaChat({super.key, required this.conversationId, this.draft});

  @override
  State<PantallaChat> createState() => _PantallaChatState();
}

class _PantallaChatState extends State<PantallaChat> {
  late final _text = TextEditingController(text: widget.draft ?? '');
  final _scroll = ScrollController();
  bool _loading = true;
  bool _sending = false;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final store = PawStore.instance;
    await runGuarded(context, () => store.loadMessages(widget.conversationId));
    if (!mounted) return;
    setState(() => _loading = false);
    runGuarded(context, () => store.markChatRead(widget.conversationId));
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final ok = await runGuarded(
      context,
      () => PawStore.instance
          .sendMessage(widget.conversationId, text)
          .then((_) => true),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok == true) _text.clear();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final chat = store.conversationById(widget.conversationId);
        final messages = store.messagesOf(widget.conversationId);
        if (messages.length != _lastCount) {
          // Llegó un mensaje: bajar y marcarlo como leído.
          _lastCount = messages.length;
          _scrollToEnd();
          if (!_loading) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => store.markChatRead(widget.conversationId),
            );
          }
        }
        final title = chat == null
            ? 'Chat'
            : '${chat.otherName(store.myId)} · ${chat.petName}';
        return Scaffold(
          appBar: PawAppBar(
            title: title,
            actions: [
              if (chat != null && store.petById(chat.petId) != null)
                IconButton(
                  tooltip: 'Ver reporte',
                  icon: const Icon(Icons.pets),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PantallaDetalleReporte(petId: chat.petId),
                    ),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              'Escribe el primer mensaje 👋\n'
                              'Cuéntale dónde y cuándo viste a la mascota.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          itemCount: messages.length,
                          itemBuilder: (context, i) => _Bubble(
                            message: messages[i],
                            mine: messages[i].authorId == store.myId,
                          ),
                        ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    border: Border(
                      top: BorderSide(color: AppColors.surfaceBorder),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: PawTextField(
                          controller: _text,
                          hint: 'Escribe un mensaje',
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Enviar',
                        onPressed: _sending ? null : _send,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(50, 50),
                        ),
                        icon: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;

  const _Bubble({required this.message, required this.mine});

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(message.time).format(context);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.text,
              style: TextStyle(
                fontSize: 14,
                color: mine ? Colors.white : AppColors.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              time,
              style: TextStyle(
                fontSize: 10,
                color: mine ? Colors.white70 : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
