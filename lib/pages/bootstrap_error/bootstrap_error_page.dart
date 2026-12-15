import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

class BootstrapErrorPage extends StatefulWidget {
  static const route = '/bootstrap-error';

  const BootstrapErrorPage({super.key});

  @override
  State<BootstrapErrorPage> createState() => _BootstrapErrorPageState();
}

class _BootstrapErrorPageState extends State<BootstrapErrorPage> {
  bool _isRetrying = false;

  Future<void> _retry() async {
    if (_isRetrying) return;
    setState(() => _isRetrying = true);
    try {
      await context.read<AuthService>().initializeAuthState();
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
  }

  void _goToSetup() {
    if (_isRetrying) return;
    context.read<AuthNotifier>().setState(AuthRouteState.needsSetup);
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthNotifier>().state;
    final isStorageError = authState == AuthRouteState.storageError;

    final icon = isStorageError ? Symbols.lock : Symbols.cloud_off;
    final iconBgColor = isStorageError
        ? WsColors.warningTint
        : WsColors.dangerTint;
    final iconColor = isStorageError ? WsColors.warning : WsColors.danger;

    final title = isStorageError
        ? 'Erro ao acessar credenciais'
        : 'Sem conexão com o servidor';
    final description = isStorageError
        ? 'Não foi possível acessar as credenciais salvas neste dispositivo. Tente novamente ou configure uma nova chave de acesso.'
        : 'Não foi possível conectar ao servidor para validar sua sessão. Verifique sua internet e tente novamente.';

    final isMobile = MediaQuery.sizeOf(context).width < 800;
    return Scaffold(
      backgroundColor: WsColors.surfaceSubtle,
      body: SafeArea(
        child: isMobile
            ? _buildMobileContent(
                icon: icon,
                iconBgColor: iconBgColor,
                iconColor: iconColor,
                title: title,
                description: description,
              )
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 48,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _ErrorBrand(),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: SizedBox(
                          width: double.infinity,
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: WsColors.surface,
                              borderRadius: BorderRadius.circular(WsRadius.lg),
                              border: Border.all(color: WsColors.border),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: iconBgColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(icon, color: iconColor, size: 28),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: WsTextStyles.headlineMd.copyWith(
                                    color: WsColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  description,
                                  textAlign: TextAlign.center,
                                  style: WsTextStyles.bodySm.copyWith(
                                    color: WsColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  child: Semantics(
                                    identifier: 'bootstrapError.retry',
                                    child: FilledButton(
                                      onPressed: _isRetrying ? null : _retry,
                                      style: _isRetrying
                                          ? FilledButton.styleFrom(
                                              disabledBackgroundColor: WsColors
                                                  .primary
                                                  .withValues(alpha: 0.75),
                                              disabledForegroundColor:
                                                  WsColors.onPrimary,
                                            )
                                          : null,
                                      child: _isRetrying
                                          ? const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color:
                                                            WsColors.onPrimary,
                                                      ),
                                                ),
                                                SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    'Tentando...',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Symbols.refresh,
                                                  size: 18,
                                                  color: WsColors.onPrimary,
                                                ),
                                                SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    'Tentar novamente',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: Semantics(
                                    identifier: 'bootstrapError.setup',
                                    child: OutlinedButton(
                                      onPressed: _isRetrying
                                          ? null
                                          : _goToSetup,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Symbols.vpn_key,
                                            size: 18,
                                            color: _isRetrying
                                                ? WsColors.textMuted
                                                : WsColors.textSecondary,
                                          ),
                                          const SizedBox(width: 8),
                                          const Flexible(
                                            child: Text(
                                              'Configurar outra chave',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildMobileContent({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String description,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _ErrorBrand(),
            const SizedBox(height: 20),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SizedBox(
                width: double.infinity,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: WsColors.surface,
                    borderRadius: BorderRadius.circular(WsRadius.lg),
                    border: Border.all(color: WsColors.border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: 16,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: iconBgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: iconColor, size: 28),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        spacing: 6,
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: WsTextStyles.headlineMd.copyWith(
                              color: WsColors.textPrimary,
                            ),
                          ),
                          Text(
                            description,
                            textAlign: TextAlign.center,
                            style: WsTextStyles.bodySm.copyWith(
                              color: WsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          Semantics(
                            identifier: 'bootstrapError.retry',
                            child: FilledButton(
                              onPressed: _isRetrying ? null : _retry,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                textStyle: WsTextStyles.labelLg.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    WsRadius.sm,
                                  ),
                                ),
                                disabledBackgroundColor: _isRetrying
                                    ? WsColors.primary.withValues(alpha: 0.75)
                                    : null,
                                disabledForegroundColor: _isRetrying
                                    ? WsColors.onPrimary
                                    : null,
                              ),
                              child: _isRetrying
                                  ? const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: WsColors.onPrimary,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'Tentando...',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    )
                                  : const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Symbols.refresh,
                                          size: 18,
                                          color: WsColors.onPrimary,
                                        ),
                                        SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'Tentar novamente',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          Semantics(
                            identifier: 'bootstrapError.setup',
                            child: OutlinedButton(
                              onPressed: _isRetrying ? null : _goToSetup,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                foregroundColor: WsColors.textPrimary,
                                backgroundColor: WsColors.surface,
                                textStyle: WsTextStyles.labelLg.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    WsRadius.sm,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Symbols.vpn_key,
                                    size: 18,
                                    color: _isRetrying
                                        ? WsColors.textMuted
                                        : WsColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  const Flexible(
                                    child: Text(
                                      'Configurar outra chave',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBrand extends StatelessWidget {
  const _ErrorBrand();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: WsColors.primary,
            borderRadius: BorderRadius.circular(WsRadius.md),
          ),
          child: const Icon(Symbols.dns, size: 20, color: WsColors.onPrimary),
        ),
        const SizedBox(height: 8),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Eletroluk WorkShop',
              textAlign: TextAlign.center,
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
            Text(
              'Gestão de Oficina',
              textAlign: TextAlign.center,
              style: WsTextStyles.labelMd.copyWith(
                fontWeight: FontWeight.w400,
                color: WsColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
