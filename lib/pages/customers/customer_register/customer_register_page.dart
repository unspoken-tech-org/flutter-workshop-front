import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/controllers/customer_register_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/widgets/customer_register_form.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:provider/provider.dart';

class CustomerRegisterPage extends StatefulWidget {
  static const String route = 'customer_register';

  const CustomerRegisterPage({super.key});

  @override
  State<CustomerRegisterPage> createState() => _CustomerRegisterPageState();
}

class _CustomerRegisterPageState extends State<CustomerRegisterPage> {
  static const double _mobileBreakpoint = 800;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width < _mobileBreakpoint
        ? WsSpacing.lg
        : WsSpacing.pageMargin;
    return ChangeNotifierProvider(
      lazy: false,
      create: (context) =>
          CustomerRegisterController(context.read<CustomerRepository>()),
      child: ProviderUiMessageListener<CustomerRegisterController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          child: SingleChildScrollView(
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
