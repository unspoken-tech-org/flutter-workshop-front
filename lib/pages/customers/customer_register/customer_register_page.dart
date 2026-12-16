import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/controllers/customer_register_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/widgets/customer_register_form.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

class CustomerRegisterPage extends StatefulWidget {
  static const String route = 'customer_register';

  const CustomerRegisterPage({super.key});

  @override
  State<CustomerRegisterPage> createState() => _CustomerRegisterPageState();
}

class _CustomerRegisterPageState extends State<CustomerRegisterPage> {
  static const double _mobileBreakpoint = 800;

  final GlobalKey<CustomerRegisterFormState> _formKey =
      GlobalKey<CustomerRegisterFormState>();

  Widget _buildMobileContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: KeyboardRevealScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: CustomerRegisterForm(key: _formKey, compact: true),
          ),
        ),
        _MobileRegisterFooter(formKey: _formKey),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < _mobileBreakpoint;
    final horizontal = isMobile ? WsSpacing.lg : WsSpacing.pageMargin;
    return ChangeNotifierProvider(
      lazy: false,
      create: (context) =>
          CustomerRegisterController(context.read<CustomerRepository>()),
      child: ProviderUiMessageListener<CustomerRegisterController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          hasMobileFooter: true,
          child: isMobile
              ? _buildMobileContent()
              : SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontal,
                    vertical: WsSpacing.xxl,
                  ),
                  child: const CustomerRegisterForm(),
                ),
        ),
      ),
    );
  }
}

class _MobileRegisterFooter extends StatelessWidget {
  final GlobalKey<CustomerRegisterFormState> formKey;

  const _MobileRegisterFooter({required this.formKey});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            spacing: 10,
            children: [
              Semantics(
                identifier: 'customerRegister.clear',
                button: true,
                child: OutlinedButton.icon(
                  onPressed: () => formKey.currentState?.clear(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    textStyle: WsTextStyles.bodyMd.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(WsRadius.sm),
                    ),
                  ),
                  icon: const Icon(
                    Symbols.refresh,
                    size: 18,
                    color: WsColors.textMuted,
                  ),
                  label: const Text('Limpar'),
                ),
              ),
              Expanded(
                child: Selector<CustomerRegisterController, bool>(
                  selector: (context, controller) =>
                      controller.isCreatingCustomer,
                  builder: (context, isCreatingCustomer, _) {
                    return Semantics(
                      identifier: 'customerRegister.submit',
                      button: true,
                      child: FilledButton.icon(
                        onPressed: isCreatingCustomer
                            ? null
                            : () => formKey.currentState?.submit(context),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          textStyle: WsTextStyles.bodyMd.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(WsRadius.sm),
                          ),
                        ),
                        icon: isCreatingCustomer
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: WsColors.onPrimary,
                                ),
                              )
                            : const Icon(Symbols.person_add, size: 18),
                        label: Text(
                          isCreatingCustomer
                              ? 'Cadastrando...'
                              : 'Cadastrar cliente',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
