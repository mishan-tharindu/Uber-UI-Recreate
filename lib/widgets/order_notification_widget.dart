import 'dart:async';
import 'package:flutter/material.dart';

class OrderNotificationWidget extends StatefulWidget {
  final Map<String, dynamic> orderData;
  final String orderId;
  final VoidCallback onAccept;
  final VoidCallback onClose;

  const OrderNotificationWidget({
    super.key,
    required this.orderData,
    required this.orderId,
    required this.onAccept,
    required this.onClose,
  });

  @override
  State<OrderNotificationWidget> createState() => _OrderNotificationWidgetState();
}

class _OrderNotificationWidgetState extends State<OrderNotificationWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final int _duration = 15; // 15 seconds

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: _duration),
    );

    _controller.reverse(from: 1.0);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) {
        widget.onClose();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F8D4F),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.restaurant, color: Colors.white, size: 14),
                    SizedBox(width: 5),
                    Text("Delivery (2)", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ),
              IconButton(
                onPressed: widget.onClose,
                icon: const Icon(Icons.close, color: Colors.grey),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          
          // Price
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "${widget.orderData['currency'] ?? 'LKR'} ${widget.orderData['price']?.toString() ?? '0.00'}",
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
          ),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text("Earnings after service fee", style: TextStyle(color: Colors.grey, fontSize: 12)),
          ),
          const Divider(height: 25),
          
          // Time and Distance
          Row(
            children: [
              const Icon(Icons.access_time_filled, size: 16),
              const SizedBox(width: 8),
              Text(widget.orderData['time'] ?? '18 min (1.7 km) total', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 15),
          
          // Pickup/Dropoff
          Row(
            children: [
              Column(
                children: [
                  const Icon(Icons.circle, size: 8, color: Colors.black),
                  Container(width: 2, height: 20, color: Colors.grey.shade300),
                  const Icon(Icons.square, size: 8, color: Colors.black),
                ],
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.orderData['pickup'] ?? 'Pickup location', 
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),
                    Text(widget.orderData['dropoff'] ?? 'Dropoff location',
                      style: const TextStyle(fontSize: 14),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Accept Button with Smooth Progress Bar
          GestureDetector(
            onTap: widget.onAccept,
            child: Container(
              width: double.infinity,
              height: 55,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFF1F8D4F).withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      // Progress Fill
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: _controller.value,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F8D4F),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      // Text
                      const Text(
                        "Accept", 
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
