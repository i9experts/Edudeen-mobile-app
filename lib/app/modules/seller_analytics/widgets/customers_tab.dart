import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/app/components/custom_refresh_wrapper.dart';
import 'package:book_store_app/app/data/models/analytics/customer_analytics_model.dart';
import 'package:book_store_app/app/modules/seller_analytics/controllers/seller_analytics_controller.dart';
import 'package:book_store_app/app/modules/seller_analytics/widgets/analytics_shimmer.dart';
import 'package:book_store_app/core/theme/base_spacing.dart';
import 'package:book_store_app/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CustomersTab extends StatelessWidget {
  final SellerAnalyticsController controller;
  const CustomersTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingCustomers.value) return const AnalyticsShimmer();

      final data = controller.customers.value;

      return CustomRefreshWrapper(
        onRefresh: controller.loadCustomers,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            BaseSpacing.md,
            BaseSpacing.sm,
            BaseSpacing.md,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _NewVsReturningCard(data: data),
            SizedBox(height: BaseSpacing.md),
            _SectionCard(
              title: 'Average Lifetime Value',
              child: Text(CurrencyFormatter.amount(
                  data.averageLifetimeValue,
                  controller.currency,
                ), style: TextStyle(color: Luxe.brand, fontSize: 26, fontWeight: FontWeight.w800)),
            ),
            SizedBox(height: BaseSpacing.md),
            _SectionCard(
              title: 'Top Customers by Lifetime Value',
              child: data.topCustomersByLtv.isEmpty
                  ? Text('No customers yet', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600))
                  : Column(
                      children: data.topCustomersByLtv
                          .map(
                            (c) => _CustomerRow(
                              customer: c,
                              currency: controller.currency,
                            ),
                          )
                          .toList(),
                    ),
            ),
            if (data.geographicBreakdown.isNotEmpty) ...[
              SizedBox(height: BaseSpacing.md),
              _SectionCard(
                title: 'Orders by Region',
                child: Column(
                  children: data.geographicBreakdown
                      .map(
                        (g) => Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: BaseSpacing.xxs + 1,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(g.state, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12, fontWeight: FontWeight.w600)),
                              Text('${g.orders} orders · ${CurrencyFormatter.amount(g.revenue, controller.currency, decimals: 0)}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
            SizedBox(height: BaseSpacing.xxl),
          ],
        ),
      );
    });
  }
}

class _NewVsReturningCard extends StatelessWidget {
  final CustomerAnalyticsModel data;
  const _NewVsReturningCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final hasActivity = data.newVsReturning.any(
      (p) => p.newCustomers > 0 || p.returningCustomers > 0,
    );
    final maxY = data.newVsReturning
        .map((p) => p.newCustomers + p.returningCustomers)
        .fold<int>(0, (a, b) => a > b ? a : b)
        .toDouble();

    return LuxeSurface(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('New vs Returning', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.w700)),
              const Spacer(),
              _Dot(color: Luxe.brand, label: 'New'),
              SizedBox(width: BaseSpacing.sm),
              _Dot(color: Theme.of(context).colorScheme.outlineVariant, label: 'Returning'),
            ],
          ),
          SizedBox(height: BaseSpacing.md),
          if (!hasActivity)
            Padding(
              padding: EdgeInsets.symmetric(vertical: BaseSpacing.xl),
              child: Center(
                child: Text('No customer activity in this period', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            )
          else
            SizedBox(
              height: 160,
              child: BarChart(
                BarChartData(
                  maxY: maxY == 0 ? 10 : maxY * 1.2,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: Theme.of(context).colorScheme.outlineVariant, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  barGroups: data.newVsReturning.asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barsSpace: 2,
                      barRods: [
                        BarChartRodData(
                          toY: e.value.newCustomers.toDouble(),
                          color: Luxe.brand,
                          width: 8,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        BarChartRodData(
                          toY: e.value.returningCustomers.toDouble(),
                          color: Theme.of(context).colorScheme.outlineVariant,
                          width: 8,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final String label;
  const _Dot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: BaseSpacing.xxs),
        Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return LuxeSurface(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.w700)),
          SizedBox(height: BaseSpacing.sm),
          child,
        ],
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  final TopCustomerModel customer;
  final String? currency;
  const _CustomerRow({required this.customer, this.currency});

  @override
  Widget build(BuildContext context) {
    final initials = customer.name.trim().isNotEmpty
        ? customer.name.trim()[0].toUpperCase()
        : '?';
    return Padding(
      padding: EdgeInsets.symmetric(vertical: BaseSpacing.xs),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Luxe.brand.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(initials, style: TextStyle(color: Luxe.brand, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          SizedBox(width: BaseSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(customer.name, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12, fontWeight: FontWeight.w600)),
                Text('${customer.totalOrders} orders', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Text(CurrencyFormatter.amount(
              customer.lifetimeValue,
              currency,
              decimals: 0,
            ), style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
