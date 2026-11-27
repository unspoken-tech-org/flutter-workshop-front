import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

class ApQuickLookupBar extends StatefulWidget {
  final String? errorText;
  final void Function(String code) onSearch;

  const ApQuickLookupBar({super.key, required this.onSearch, this.errorText});

  @override
  State<ApQuickLookupBar> createState() => _ApQuickLookupBarState();
}

class _ApQuickLookupBarState extends State<ApQuickLookupBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit([String? overrideCode]) {
    final code = (overrideCode ?? _controller.text).trim();
    if (overrideCode != null) {
      _controller.text = overrideCode;
    }
    widget.onSearch(code);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const Row(
            spacing: 8,
            children: [
              Icon(
                Icons.qr_code_scanner,
                size: 20,
                color: WsColors.primaryDark,
              ),
              Expanded(
                child: Text(
                  'Atalho rápido por código do aparelho (AP-XXXX)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 520;
              final input = CustomTextField(
                semanticsIdentifier: 'proto.newOrder.apLookupInput',
                controller: _controller,
                hintText: 'Digite o código (ex: AP-0482 ou AP-0190)',
                icon: Icons.tag,
                onFieldSubmitted: (_) => _submit(),
              );
              final button = Semantics(
                identifier: 'proto.newOrder.apLookupButton',
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('Buscar AP'),
                  ),
                ),
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [input, button],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(child: input),
                  button,
                ],
              );
            },
          ),
          if (widget.errorText != null)
            Text(
              widget.errorText!,
              style: TextStyle(
                color: Colors.red.shade700,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Exemplos rápidos:',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              _QuickApChip(
                code: 'AP-0482',
                hint: 'Makita • Garantia',
                semanticsId: 'proto.newOrder.quickAp0482',
                onTap: () => _submit('AP-0482'),
              ),
              _QuickApChip(
                code: 'AP-0190',
                hint: 'Bosch • Garantia',
                semanticsId: 'proto.newOrder.quickAp0190',
                onTap: () => _submit('AP-0190'),
              ),
              _QuickApChip(
                code: 'AP-0512',
                hint: 'Electrolux',
                semanticsId: 'proto.newOrder.quickAp0512',
                onTap: () => _submit('AP-0512'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickApChip extends StatelessWidget {
  final String code;
  final String hint;
  final String semanticsId;
  final VoidCallback onTap;

  const _QuickApChip({
    required this.code,
    required this.hint,
    required this.semanticsId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsId,
      child: ActionChip(
        avatar: const Icon(Icons.bolt, size: 16),
        label: Text('$code ($hint)'),
        onPressed: onTap,
        backgroundColor: Colors.white,
        side: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }
}
