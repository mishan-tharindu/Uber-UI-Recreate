import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AppFirebaseService {
  static final AppFirebaseService _instance = AppFirebaseService._internal();
  factory AppFirebaseService() => _instance;
  AppFirebaseService._internal();

  Stream<QuerySnapshot> getReadyOrders() {
    return FirebaseFirestore.instance
        .collection('orders')
        .where('status', isEqualTo: 'Ready')
        .snapshots();
  }

  Future<QuerySnapshot> getFirstPreparingOrder() {
    return FirebaseFirestore.instance
        .collection('orders')
        .where('status', isEqualTo: 'Preparing')
        .limit(1)
        .get();
  }

  Future<void> updateOrderStatus(String docId, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(docId)
          .update({'status': newStatus});
      debugPrint("Order $docId status updated to $newStatus");
    } catch (e) {
      debugPrint("Error updating order status: $e");
    }
  }
}
