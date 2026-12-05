import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/buyer.dart';
import '../models/crm_activity.dart';
import '../models/crm_settings.dart';
import '../models/expo.dart';
import '../models/planner_task.dart';
import '../models/product_price.dart';
import '../models/quotation_order.dart';
import '../models/rfq_item.dart';
import '../models/sample_dispatch.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  // Collection references (buyers, expos, prices, price_history)
  CollectionReference<Map<String, dynamic>> get _buyersCol =>
      _db.collection('buyers');
  CollectionReference<Map<String, dynamic>> get _exposCol =>
      _db.collection('expos');
  CollectionReference<Map<String, dynamic>> get _pricesCol =>
      _db.collection('prices');
  CollectionReference<Map<String, dynamic>> get _historyCol =>
      _db.collection('price_history');

  // ===========================================================================
  // 1. BUYERS CRUD & REALTIME STREAMS
  // ===========================================================================

  Stream<List<Buyer>> streamBuyers() {
    return _buyersCol.snapshots().map((snapshot) {
      int idx = 1;
      final list = snapshot.docs.map((doc) {
        return Buyer.fromJson(doc.data(), idx++, doc.id);
      }).toList();
      list.sort((a, b) => a.srNo.compareTo(b.srNo));
      return list;
    });
  }

  Future<List<Buyer>> fetchBuyers() async {
    try {
      final snapshot = await _buyersCol.get();
      int idx = 1;
      final list = snapshot.docs
          .map((doc) => Buyer.fromJson(doc.data(), idx++, doc.id))
          .toList();
      list.sort((a, b) => a.srNo.compareTo(b.srNo));
      return list;
    } catch (e) {
      debugPrint('FirestoreService: fetchBuyers error: $e');
      return [];
    }
  }

  Future<bool> saveBuyer(Buyer buyer) async {
    try {
      final docId = buyer.id.isNotEmpty
          ? buyer.id
          : Buyer.formatBuyerId(buyer.srNo);
      await _buyersCol.doc(docId).set(buyer.toJson(), SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('FirestoreService: saveBuyer error: $e');
      return false;
    }
  }

  Future<bool> deleteBuyer(String id) async {
    try {
      await _buyersCol.doc(id).delete();
      return true;
    } catch (e) {
      debugPrint('FirestoreService: deleteBuyer error: $e');
      return false;
    }
  }

  Future<int> batchSaveBuyers(List<Buyer> buyers) async {
    int count = 0;
    try {
      // Firestore batch limit is 500 writes
      const int batchSize = 400;
      for (int i = 0; i < buyers.length; i += batchSize) {
        final batch = _db.batch();
        final end = (i + batchSize < buyers.length)
            ? i + batchSize
            : buyers.length;
        for (int j = i; j < end; j++) {
          final b = buyers[j];
          final docId = b.id.isNotEmpty ? b.id : Buyer.formatBuyerId(b.srNo);
          batch.set(_buyersCol.doc(docId), b.toJson(), SetOptions(merge: true));
        }
        await batch.commit();
        count += (end - i);
      }
    } catch (e) {
      debugPrint('FirestoreService: batchSaveBuyers error: $e');
    }
    return count;
  }

  // ===========================================================================
  // 2. EXPOS CRUD & REALTIME STREAMS
  // ===========================================================================

  Stream<List<ExpoItem>> streamExpos() {
    return _exposCol.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ExpoItem.fromJson(doc.data())).toList();
    });
  }

  Future<List<ExpoItem>> fetchExpos() async {
    try {
      final snapshot = await _exposCol.get();
      return snapshot.docs.map((doc) => ExpoItem.fromJson(doc.data())).toList();
    } catch (e) {
      debugPrint('FirestoreService: fetchExpos error: $e');
      return [];
    }
  }

  Future<bool> saveExpo(ExpoItem expo) async {
    try {
      await _exposCol.doc(expo.id).set(expo.toJson(), SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('FirestoreService: saveExpo error: $e');
      return false;
    }
  }

  Future<bool> deleteExpo(String id) async {
    try {
      await _exposCol.doc(id).delete();
      return true;
    } catch (e) {
      debugPrint('FirestoreService: deleteExpo error: $e');
      return false;
    }
  }

  Future<int> batchSaveExpos(List<ExpoItem> expos) async {
    int count = 0;
    try {
      final batch = _db.batch();
      for (final e in expos) {
        batch.set(_exposCol.doc(e.id), e.toJson(), SetOptions(merge: true));
        count++;
      }
      await batch.commit();
    } catch (e) {
      debugPrint('FirestoreService: batchSaveExpos error: $e');
    }
    return count;
  }

  // ===========================================================================
  // 3. PRODUCT PRICES & HISTORY
  // ===========================================================================

  Stream<List<ProductPrice>> streamPrices() {
    return _pricesCol.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => ProductPrice.fromJson(doc.data()))
          .toList();
    });
  }

  Future<List<ProductPrice>> fetchPrices() async {
    try {
      final snapshot = await _pricesCol.get();
      return snapshot.docs
          .map((doc) => ProductPrice.fromJson(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('FirestoreService: fetchPrices error: $e');
      return [];
    }
  }

  Future<bool> savePrice(ProductPrice price) async {
    try {
      await _pricesCol
          .doc(price.id)
          .set(price.toJson(), SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('FirestoreService: savePrice error: $e');
      return false;
    }
  }

  Future<bool> deletePrice(String productId) async {
    try {
      await _pricesCol.doc(productId).delete();
      return true;
    } catch (e) {
      debugPrint('FirestoreService: deletePrice error: $e');
      return false;
    }
  }

  Future<int> batchSavePrices(List<ProductPrice> prices) async {
    int count = 0;
    try {
      final batch = _db.batch();
      for (final p in prices) {
        batch.set(_pricesCol.doc(p.id), p.toJson(), SetOptions(merge: true));
        count++;
      }
      await batch.commit();
    } catch (e) {
      debugPrint('FirestoreService: batchSavePrices error: $e');
    }
    return count;
  }

  Future<List<PriceHistoryItem>> fetchPriceHistory() async {
    try {
      final snapshot = await _historyCol
          .orderBy('recordedAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => PriceHistoryItem.fromJson(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('FirestoreService: fetchPriceHistory error: $e');
      return [];
    }
  }

  Future<bool> savePriceHistory(PriceHistoryItem item) async {
    try {
      final docId = item.historyId.isNotEmpty
          ? item.historyId
          : '${item.productId}_${item.recordedAt}';
      await _historyCol.doc(docId).set(item.toJson(), SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('FirestoreService: savePriceHistory error: $e');
      return false;
    }
  }

  Future<int> batchSavePriceHistory(List<PriceHistoryItem> items) async {
    int count = 0;
    try {
      const int batchSize = 400;
      for (int i = 0; i < items.length; i += batchSize) {
        final batch = _db.batch();
        final end = (i + batchSize < items.length)
            ? i + batchSize
            : items.length;
        for (int j = i; j < end; j++) {
          final item = items[j];
          final docId = item.historyId.isNotEmpty
              ? item.historyId
              : '${item.productId}_${item.recordedAt}';
          batch.set(
            _historyCol.doc(docId),
            item.toJson(),
            SetOptions(merge: true),
          );
          count++;
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('FirestoreService: batchSavePriceHistory error: $e');
    }
    return count;
  }

  // ===========================================================================
  // 4. SHARED ADDITIVE COLLECTION HELPERS & CRM MODULE COLLECTIONS
  // ===========================================================================

  Future<List<T>> _fetchCollection<T>(
    String collectionName,
    T Function(Map<String, dynamic> json) fromJson, {
    String? orderByField,
    bool descending = true,
    int limitCount = 500,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _db.collection(collectionName);
      if (orderByField != null) {
        query = query.orderBy(orderByField, descending: descending);
      }
      final snapshot = await query.limit(limitCount).get();
      return snapshot.docs.map((doc) => fromJson(doc.data())).toList();
    } catch (e) {
      debugPrint(
        'FirestoreService: _fetchCollection($collectionName) error: $e',
      );
      return [];
    }
  }

  Future<bool> _saveDoc(
    String collectionName,
    String docId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _db
          .collection(collectionName)
          .doc(docId)
          .set(data, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint(
        'FirestoreService: _saveDoc($collectionName/$docId) error: $e',
      );
      return false;
    }
  }

  Future<bool> _deleteDoc(String collectionName, String docId) async {
    try {
      await _db.collection(collectionName).doc(docId).delete();
      return true;
    } catch (e) {
      debugPrint(
        'FirestoreService: _deleteDoc($collectionName/$docId) error: $e',
      );
      return false;
    }
  }

  // Activities
  Future<List<CrmActivity>> fetchActivities({int limit = 500}) =>
      _fetchCollection(
        'activities',
        CrmActivity.fromJson,
        orderByField: 'date',
        descending: true,
        limitCount: limit,
      );

  Future<bool> saveActivity(CrmActivity activity) =>
      _saveDoc('activities', activity.id, activity.toJson());

  Future<bool> deleteActivity(String id) => _deleteDoc('activities', id);

  // RFQs
  Future<List<RfqItem>> fetchRfqs({int limit = 500}) => _fetchCollection(
    'rfqs',
    RfqItem.fromJson,
    orderByField: 'createdAt',
    descending: true,
    limitCount: limit,
  );

  Future<bool> saveRfq(RfqItem rfq) => _saveDoc('rfqs', rfq.id, rfq.toJson());

  Future<bool> deleteRfq(String id) => _deleteDoc('rfqs', id);

  // Quotations & Orders
  Future<List<QuotationOrder>> fetchQuotations({int limit = 500}) =>
      _fetchCollection(
        'quotations',
        QuotationOrder.fromJson,
        orderByField: 'quoteDate',
        descending: true,
        limitCount: limit,
      );

  Future<bool> saveQuotation(QuotationOrder quote) =>
      _saveDoc('quotations', quote.id, quote.toJson());

  Future<bool> deleteQuotation(String id) => _deleteDoc('quotations', id);

  // Planner Tasks
  Future<List<PlannerTask>> fetchPlannerTasks({int limit = 500}) =>
      _fetchCollection(
        'planner_tasks',
        PlannerTask.fromJson,
        orderByField: 'scheduledDate',
        descending: true,
        limitCount: limit,
      );

  Future<bool> savePlannerTask(PlannerTask task) =>
      _saveDoc('planner_tasks', task.id, task.toJson());

  Future<bool> deletePlannerTask(String id) => _deleteDoc('planner_tasks', id);

  // Samples Tracker
  Future<List<SampleDispatch>> fetchSamples({int limit = 500}) =>
      _fetchCollection(
        'samples',
        SampleDispatch.fromJson,
        orderByField: 'createdAt',
        descending: true,
        limitCount: limit,
      );

  Future<bool> saveSample(SampleDispatch sample) =>
      _saveDoc('samples', sample.id, sample.toJson());

  Future<bool> deleteSample(String id) => _deleteDoc('samples', id);

  // Settings
  Future<CrmSettings?> fetchSettings() async {
    try {
      final doc = await _db.collection('crm_settings').doc('default').get();
      if (!doc.exists || doc.data() == null) return null;
      return CrmSettings.fromJson(doc.data()!);
    } catch (e) {
      debugPrint('FirestoreService: fetchSettings error: $e');
      return null;
    }
  }

  Future<bool> saveSettings(CrmSettings settings) =>
      _saveDoc('crm_settings', 'default', settings.toJson());

  /// Verifies Firestore read connectivity without mutating any data.
  Future<bool> checkConnection() async {
    try {
      await _buyersCol.limit(1).get();
      return true;
    } catch (e) {
      debugPrint('FirestoreService: checkConnection error: $e');
      return false;
    }
  }
}
