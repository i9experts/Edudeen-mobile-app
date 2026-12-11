import 'package:book_store_app/app/components/app_search_field.dart';
import 'package:book_store_app/app/components/buyer_states.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/components/svg_icon.dart';
import 'package:book_store_app/app/modules/messaging/controllers/conversations_controller.dart';
import 'package:book_store_app/app/modules/messaging/widgets/conversation_tile.dart';
import 'package:book_store_app/app/modules/messaging/widgets/conversations_shimmer.dart';
import 'package:book_store_app/config/resources/app_icons.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Buyer inbox (Luxe). Pattern: the seller-messages list from the HTML
/// (search, All/Unread chips, raised conversation rows with an unread dot).
class ConversationsView extends StatelessWidget {
  ConversationsView({super.key});

  final ConversationsController c = Get.put(ConversationsController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Messages'.tr),
      body: Column(
        children: [
          _SearchBar(c: c),
          _FilterChips(c: c),
          Expanded(
            child: Obx(() {
              if (c.isLoading.value) return const ConversationsShimmer();
              if (c.conversations.isEmpty) {
                return BuyerEmpty(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'No messages yet'.tr,
                  body: 'Messages with sellers you contact will show up here.'.tr,
                );
              }
              final convs = c.filteredConversations;
              if (convs.isEmpty) {
                return BuyerEmpty(icon: Icons.search_off_rounded, title: 'No conversations match'.tr);
              }
              return CustomRefreshWrapper(
                onRefresh: c.loadConversations,
                child: ListView.separated(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 28),
                  itemCount: convs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final conv = convs[i];
                    return LuxeRise(
                      order: i > 5 ? 5 : i,
                      child: ConversationTile(conversation: conv, onTap: () => c.openChat(conv)),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.c});
  final ConversationsController c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 10),
      child: Obx(
        () => AppSearchField(
          controller: c.searchController,
          onChanged: c.onSearch,
          staticHint: 'Search messages'.tr,
          suffixIcon: c.searchQuery.value.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    c.searchController.clear();
                    c.onSearch('');
                  },
                  child: SvgIcon(assetName: AppIcons.cross, color: Theme.of(context).colorScheme.onSurface),
                )
              : null,
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.c});
  final ConversationsController c;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => LuxeFilterBar<bool>(
        translate: true,
        title: 'Filter messages'.tr,
        values: const [false, true],
        selected: c.unreadOnly.value,
        labelOf: (unread) => unread ? 'Unread'.tr : 'All'.tr,
        iconOf: (unread) => unread ? Icons.mark_chat_unread_outlined : Icons.forum_outlined,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        onSelected: c.setUnreadOnly,
      ),
    );
  }
}
