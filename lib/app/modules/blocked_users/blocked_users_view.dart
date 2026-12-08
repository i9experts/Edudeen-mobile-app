import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/components/custom_confirm_dialog.dart';
import 'package:book_store_app/app/data/repositories/messaging_repository.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class BlockedUsersController extends GetxController {
  BlockedUsersController({MessagingRepository? repo}) : _repo = repo ?? MessagingRepository();
  final MessagingRepository _repo;
  final RxList<BlockedUser> users = <BlockedUser>[].obs;
  final RxBool loading = true.obs;
  final RxBool failed = false.obs;
  final RxnString busyId = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    failed.value = false;
    final list = await _repo.listBlocks();
    if (list == null) {
      failed.value = true;
    } else {
      users.assignAll(list);
    }
    loading.value = false;
  }

  Future<void> unblock(BlockedUser u) async {
    busyId.value = u.targetId;
    final ok = await _repo.unblock(u.targetId);
    busyId.value = null;
    if (ok) {
      users.removeWhere((e) => e.targetId == u.targetId);
      ToastUtil.showToast('Unblocked.'.tr);
    }
  }
}

/// Settings → Blocked users (App Store 1.2): who you blocked, with Unblock.
class BlockedUsersView extends StatelessWidget {
  const BlockedUsersView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(BlockedUsersController());
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Blocked users'.tr),
      body: Obx(() {
        if (c.loading.value) return const Center(child: CircularProgressIndicator());
        if (c.failed.value) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Could not load blocked users.'.tr),
              TextButton(onPressed: c.load, child: Text('Try again'.tr)),
            ]),
          );
        }
        if (c.users.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.block_rounded, size: 44, color: cs.onSurfaceVariant),
                const SizedBox(height: 12),
                Text("You haven't blocked anyone.".tr, key: const Key('blockedEmpty'), style: TextStyle(fontSize: 15, color: cs.onSurfaceVariant)),
              ]),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: c.load,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: c.users.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, i) {
              final u = c.users[i];
              final d = u.createdAt?.toLocal();
              return ListTile(
                key: Key('blocked_${u.targetId}'),
                leading: CircleAvatar(
                  backgroundColor: cs.surfaceContainerHighest,
                  child: (u.avatar == null || u.avatar!.isEmpty)
                      ? Icon(Icons.person_outline_rounded, color: cs.onSurfaceVariant)
                      : ClipOval(child: CommonImageView(url: u.avatar, width: 40, height: 40, fit: BoxFit.cover)),
                ),
                title: Text(u.name),
                subtitle: d == null ? null : Text('${'Blocked on'.tr} ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}'),
                trailing: Obx(() => c.busyId.value == u.targetId
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : TextButton(
                        key: Key('unblock_${u.targetId}'),
                        onPressed: () => CustomConfirmDialog.show(
                          ctx,
                          title: 'Unblock ${u.name}?'.tr,
                          message: 'They will be able to message you and you will see their listings again.'.tr,
                          confirmLabel: 'Unblock'.tr,
                          onConfirm: () => c.unblock(u),
                        ),
                        child: Text('Unblock'.tr),
                      )),
              );
            },
          ),
        );
      }),
    );
  }
}
