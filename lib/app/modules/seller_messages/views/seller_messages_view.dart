import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/modules/messaging/widgets/conversations_shimmer.dart';
import 'package:book_store_app/app/modules/seller/widgets/screen_states.dart';
import 'package:book_store_app/app/modules/seller_messages/controllers/seller_messages_controller.dart';
import 'package:book_store_app/app/modules/seller_messages/widgets/conversation_tile.dart';
import 'package:book_store_app/app/modules/seller_messages/widgets/messages_empty_state.dart';
import 'package:book_store_app/core/design/luxe_seller.dart';
import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SellerMessagesView extends StatelessWidget {
  SellerMessagesView({super.key});

  final SellerMessagesController controller = Get.put(SellerMessagesController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBarTwo(title: 'Messages'),
      body: Column(
        children: [
          _SearchBar(controller: controller),
          _FilterTabs(controller: controller),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) return const ConversationsShimmer();
              if (controller.loadFailed.value) {
                return ErrorRetry(message: 'Could not load your messages.', onRetry: controller.loadConversations);
              }
              if (controller.conversations.isEmpty) {
                return MessagesEmptyState(isArchived: controller.filter.value == InboxFilter.archived);
              }
              final convs = controller.filteredConversations;
              if (convs.isEmpty) {
                return const EmptyMessage(icon: Icons.search_off_rounded, title: 'No conversations match');
              }
              return CustomRefreshWrapper(
                onRefresh: controller.loadConversations,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  itemCount: convs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => ConversationTile(conversation: convs[i], controller: controller, onTap: () => controller.openChat(convs[i])),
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
  final SellerMessagesController controller;
  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Obx(
        () => SellerSearchField(
          controller: controller.searchController,
          onChanged: controller.onSearch,
          hint: 'Search messages',
          showClear: controller.searchQuery.value.isNotEmpty,
          onClear: () {
            controller.searchController.clear();
            controller.onSearch('');
          },
        ),
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  final SellerMessagesController controller;
  const _FilterTabs({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final key = controller.filter.value == InboxFilter.archived ? 'archived' : (controller.unreadOnly.value ? 'unread' : 'all');
      return LuxeFilterBar<String>(
        title: 'Filter messages',
        values: const ['all', 'unread', 'archived'],
        selected: key,
        labelOf: (v) => switch (v) { 'all' => 'All', 'unread' => 'Unread', _ => 'Archived' },
        iconOf: (v) => switch (v) { 'all' => Icons.forum_outlined, 'unread' => Icons.mark_chat_unread_outlined, _ => Icons.archive_outlined },
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        onSelected: controller.selectQuickFilter,
      );
    });
  }
}
