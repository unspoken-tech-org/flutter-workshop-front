import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_controller.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/infinite_scroll_listener.dart';
import 'package:provider/provider.dart';

class DuplicateMergePage extends StatefulWidget {
  static const String route = 'duplicate_merge';

  const DuplicateMergePage({super.key});

  @override
  State<DuplicateMergePage> createState() => _DuplicateMergePageState();
}

class _DuplicateMergePageState extends State<DuplicateMergePage> {
  late final DuplicateMergeController _controller;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = DuplicateMergeController(
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
    );
    unawaited(_controller.loadInitial());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<DuplicateMergeController>(
        child: WsScaffold(
          child: Consumer<DuplicateMergeController>(
            builder: (context, controller, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 24, 24, 12),
                    child: WsPageHeader(
                      title: 'Unificação de aparelhos duplicados',
                      subtitle:
                          'Revise aparelhos possivelmente duplicados do mesmo cliente preservando todas as OS',
                    ),
                  ),
                  Expanded(
                    child: controller.isLoadingInitial
                        ? const Center(child: CircularProgressIndicator())
                        : controller.groups.isEmpty
                        ? const EmptyListWidget(
                            message:
                                'Nenhum grupo candidato a duplicado encontrado.',
                          )
                        : InfiniteScrollListener(
                            scrollController: _scrollController,
                            hasMore: controller.hasMore,
                            isLoading: controller.isLoadingInitial,
                            isLoadingMore: controller.isLoadingMore,
                            loadMoreFailed: controller.loadMoreFailed,
                            onLoadMore: () => unawaited(controller.loadMore()),
                            child: ListView.separated(
                              controller: _scrollController,
                              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                              itemCount: controller.groups.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final group = controller.groups[index];
                                final target = group.devices.first;
                                final sources = group.devices
                                    .skip(1)
                                    .map((d) => d.id)
                                    .toList();
                                return WsCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: WsSpacing.sm,
                                    children: [
                                      Text(
                                        '${group.customerName} · ${group.displayDeviceName}',
                                        style: WsTextStyles.h4,
                                      ),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final d in group.devices)
                                            Chip(
                                              avatar: WsDeviceCodeBadge(
                                                code: d.code,
                                              ),
                                              label: Text('${d.orderCount} OS'),
                                            ),
                                        ],
                                      ),
                                      if (sources.isNotEmpty)
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: FilledButton(
                                            onPressed:
                                                controller.mergeCommand.running
                                                ? null
                                                : () => controller.merge(
                                                    targetId: target.id,
                                                    sourceIds: sources,
                                                  ),
                                            child: Text(
                                              'Unificar em ${target.code}',
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
