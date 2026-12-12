import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/buyer.dart';
import '../models/crm_activity.dart';
import '../models/crm_settings.dart';
import '../models/expo.dart';
import '../models/planner_task.dart';
import '../models/product_price.dart';
import '../models/quotation_order.dart';
import '../models/rfq_item.dart';
import '../models/sample_dispatch.dart';
import '../services/api_service.dart';
import '../services/firestore_service.dart';
import '../utils/dashboard_metrics.dart';
import '../utils/ist_schedule.dart';

enum MainTab {
  dashboard,
  dailyWorkArea,
  allImporters,
  contacts,
  activityLog,
  rfqs,
  samples,
  quotations,
  analytics,
  emailTemplates,
  exposVisited,
  priceList,
  reports,
  settings,
}

class BuyerProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FirestoreService _firestoreService = FirestoreService();

  List<Buyer> _buyers = [];
  List<CrmActivity> _activities = [];
  List<RfqItem> _rfqs = [];
  List<SampleDispatch> _samples = [];
  List<QuotationOrder> _quotations = [];
  List<PlannerTask> _plannerTasks = [];
  CrmSettings _settings = const CrmSettings();

  bool _isLoading = false;
  bool _isBatchLoading = false;
  bool? _firestoreConnected;
  String _searchQuery = '';
  String _statusFilter = 'All Statuses';
  String _replyFilter = 'All Replies';
  String _marketFilter = 'All'; // 'All', 'International', 'Domestic'
  String _extraBuyerFilter =
      'All'; // 'All' | 'Qualified' | 'Lost' | 'NewThisMonth' | 'Contacted' | 'Replied'
  String _followupViewFilter =
      'overdue'; // 'overdue' | 'due_today' | 'upcoming' | 'completed'
  String _rfqStatusFilter =
      'All'; // 'All' | 'Active' | 'Quoted' | 'Won' | 'Lost'
  String _sampleStageFilter =
      'All'; // 'All' | 'Due' | 'Taken (Not Sent)' | 'Dispatched' | 'Delivered' | 'Approved' | 'Re-Sample' | 'Rejected'
  String _quotationStatusFilter = 'All'; // 'All' | 'Open' | 'Won' | 'Lost'
  String _sortOrder = 'latest_last'; // 'latest_last' | 'latest_first' | 'sr_no'
  MainTab _activeTab = MainTab.dashboard;

  DashboardMetrics? _metricsCache;

  final Set<String> _selectedBuyerIds = {};
  String? _errorMessage;

  Timer? _searchDebounce;

  List<Buyer> _filteredCache = [];
  List<Buyer> _overdueCache = [];
  List<Buyer> _followupTodayCache = [];
  List<Buyer> _firstEmailCache = [];
  List<Buyer> _allFollowupQueueCache = [];

  // Category-specific pagination limits (20 records per batch)
  static const int pageSize = 20;
  int _displayedCount = 20;
  int _overdueDisplayedCount = 20;
  int _followupDisplayedCount = 20;
  int _firstEmailDisplayedCount = 20;
  int _allFollowupQueueDisplayedCount = 20;
  int _filteredDisplayedCount = 20;

  DateTime? _lastLoadMoreTime;

  void _notify() {
    if (!_isBatchLoading) {
      notifyListeners();
    }
  }

  BuyerProvider({bool autoLoad = true}) {
    if (autoLoad) {
      _isLoading = true;
      loadAllData();
    }
  }

  Future<void> loadAllData({bool forceRefresh = false}) async {
    if (_isBatchLoading) return;
    _isBatchLoading = true;
    _isLoading = true;
    notifyListeners();
    try {
      await loadSettings();
      await Future.wait([
        loadBuyers(forceRefresh: forceRefresh),
        loadExpos(forceRefresh: forceRefresh),
        loadPrices(forceRefresh: forceRefresh),
        loadPriceHistory(),
        loadActivities(),
        loadRfqs(),
        loadSamples(),
        loadQuotations(),
        loadPlannerTasks(),
        loadCalculatorSettings(),
      ]);
    } finally {
      _isBatchLoading = false;
      _isLoading = false;
      _invalidateMetrics();
      notifyListeners();
    }
  }

  // Getters
  List<Buyer> get buyers => _buyers;
  List<CrmActivity> get activities => _activities;
  List<RfqItem> get rfqs => _rfqs;
  List<SampleDispatch> get samples => _samples;
  List<QuotationOrder> get quotations => _quotations;
  List<PlannerTask> get plannerTasks => _plannerTasks;
  CrmSettings get settings => _settings;
  bool get isLoading => _isLoading;
  bool? get firestoreConnected => _firestoreConnected;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  String get replyFilter => _replyFilter;
  String get marketFilter => _marketFilter;
  String get extraBuyerFilter => _extraBuyerFilter;
  String get sortOrder => _sortOrder;
  String get followupViewFilter => _followupViewFilter;
  String get rfqStatusFilter => _rfqStatusFilter;
  String get sampleStageFilter => _sampleStageFilter;
  String get quotationStatusFilter => _quotationStatusFilter;
  MainTab get activeTab => _activeTab;

  DashboardMetrics get metrics {
    return _metricsCache ??= DashboardMetrics.compute(
      buyers: _buyers,
      rfqs: _rfqs,
      quotations: _quotations,
      activities: _activities,
      usdToInrRate: _settings.usdToInrRate,
    );
  }

  void _invalidateMetrics() {
    _metricsCache = null;
  }

  int get displayedCount => _displayedCount;
  Set<String> get selectedBuyerIds => _selectedBuyerIds;
  String? get errorMessage => _errorMessage;
  bool get isConnected => _apiService.isConnected;
  List<ExpoItem> get expos => _expos;
  ExpoItem? get selectedExpo => _selectedExpo;
  String? get scriptUrl => _apiService.scriptUrl;

  // Tabs & Settings
  void setActiveTab(MainTab tab) {
    if (_activeTab == tab) return;
    _activeTab = tab;
    // Clear search when switching tabs — each tab has an independent search state
    _searchDebounce?.cancel();
    _searchQuery = '';
    _rebuildCaches();
    resetPagination();
  }

  void resetPagination() {
    _displayedCount = pageSize;
    _overdueDisplayedCount = pageSize;
    _followupDisplayedCount = pageSize;
    _firstEmailDisplayedCount = pageSize;
    _allFollowupQueueDisplayedCount = pageSize;
    _filteredDisplayedCount = pageSize;
    notifyListeners();
  }

  void setScriptUrl(String? url) {
    _apiService.updateUrl(url ?? '');
    loadBuyers(forceRefresh: true);
  }

  static const String _localBuyersKey = 'amar_crm_local_buyers_v8';

  Future<void> _saveLocalBuyers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonStr = jsonEncode(
        _buyers.map((b) => b.toJson()).toList(),
      );
      await prefs.setString(_localBuyersKey, jsonStr);
    } catch (e) {
      debugPrint('BuyerProvider: Error saving local buyers: $e');
    }
  }

  Future<List<Buyer>> _loadLocalBuyers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString(_localBuyersKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        return decoded.map((e) => Buyer.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('BuyerProvider: Error loading local buyers: $e');
    }
    return [];
  }

  // ------------------------------------------------------------------
  // EXPOS VISITED STATE & METHODS
  // ------------------------------------------------------------------
  List<ExpoItem> _expos = [];
  ExpoItem? _selectedExpo;
  static const String _localExposKey = 'amar_crm_local_expos_v1';

  void selectExpo(ExpoItem? expo) {
    _selectedExpo = expo;
    notifyListeners();
  }

  Future<void> _saveLocalExpos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonStr = jsonEncode(_expos.map((e) => e.toJson()).toList());
      await prefs.setString(_localExposKey, jsonStr);
    } catch (e) {
      debugPrint('BuyerProvider: Error saving local expos: $e');
    }
  }

  Future<void> loadExpos({bool forceRefresh = false}) async {
    try {
      // 1. Try loading from Firestore first
      List<ExpoItem> firestoreExpos = [];
      try {
        firestoreExpos = await _firestoreService.fetchExpos();
      } catch (e) {
        debugPrint('BuyerProvider: Firestore fetchExpos note: $e');
      }

      if (firestoreExpos.isNotEmpty && !forceRefresh) {
        _expos = firestoreExpos;
      } else {
        final remoteExpos = await _apiService.fetchExpos();
        if (remoteExpos.isNotEmpty) {
          _expos = remoteExpos;
        } else {
          final prefs = await SharedPreferences.getInstance();
          final String? jsonStr = prefs.getString(_localExposKey);
          if (jsonStr != null && jsonStr.isNotEmpty) {
            final List<dynamic> decoded = jsonDecode(jsonStr);
            _expos = decoded
                .map(
                  (e) => ExpoItem.fromJson(Map<String, dynamic>.from(e as Map)),
                )
                .toList();
          }
        }

        // Auto-migrate to Firestore if empty
        if (firestoreExpos.isEmpty && _expos.isNotEmpty) {
          _firestoreService.batchSaveExpos(_expos);
        }
      }

      if (_selectedExpo != null) {
        final idx = _expos.indexWhere((x) => x.id == _selectedExpo!.id);
        if (idx != -1) {
          _selectedExpo = _expos[idx];
        } else {
          _selectedExpo = null;
        }
      }
      await _saveLocalExpos();
      _notify();
    } catch (e) {
      debugPrint('BuyerProvider: Error loading expos: $e');
    }
  }

  Future<void> addExpo(ExpoItem expo) async {
    _expos.insert(0, expo);
    await _saveLocalExpos();
    _firestoreService.saveExpo(expo);
    _apiService.saveExpoOnSheet(expo);
    notifyListeners();
  }

  Future<void> editExpo(ExpoItem updatedExpo) async {
    final index = _expos.indexWhere((e) => e.id == updatedExpo.id);
    if (index != -1) {
      _expos[index] = updatedExpo;
      if (_selectedExpo?.id == updatedExpo.id) {
        _selectedExpo = updatedExpo;
      }
      await _saveLocalExpos();
      _firestoreService.saveExpo(updatedExpo);
      _apiService.saveExpoOnSheet(updatedExpo);
      notifyListeners();
    }
  }

  Future<void> deleteExpo(String expoId) async {
    _expos.removeWhere((e) => e.id == expoId);
    if (_selectedExpo?.id == expoId) {
      _selectedExpo = null;
    }
    await _saveLocalExpos();
    _firestoreService.deleteExpo(expoId);
    _apiService.deleteExpoFromSheet(expoId);
    notifyListeners();
  }

  Future<void> addContactToExpo(String expoId, ExpoContact contact) async {
    final index = _expos.indexWhere((e) => e.id == expoId);
    if (index != -1) {
      final currentExpo = _expos[index];
      final updatedContacts = List<ExpoContact>.from(currentExpo.contacts)
        ..insert(0, contact);
      final updatedExpo = currentExpo.copyWith(contacts: updatedContacts);
      _expos[index] = updatedExpo;
      if (_selectedExpo?.id == expoId) {
        _selectedExpo = updatedExpo;
      }
      await _saveLocalExpos();
      _firestoreService.saveExpo(updatedExpo);
      _apiService.saveExpoOnSheet(updatedExpo);
      notifyListeners();
    }
  }

  Future<void> editExpoContact(
    String expoId,
    ExpoContact updatedContact,
  ) async {
    final index = _expos.indexWhere((e) => e.id == expoId);
    if (index != -1) {
      final currentExpo = _expos[index];
      final cIndex = currentExpo.contacts.indexWhere(
        (c) => c.id == updatedContact.id,
      );
      if (cIndex != -1) {
        final updatedContacts = List<ExpoContact>.from(currentExpo.contacts);
        updatedContacts[cIndex] = updatedContact;
        final updatedExpo = currentExpo.copyWith(contacts: updatedContacts);
        _expos[index] = updatedExpo;
        if (_selectedExpo?.id == expoId) {
          _selectedExpo = updatedExpo;
        }
        await _saveLocalExpos();
        _firestoreService.saveExpo(updatedExpo);
        _apiService.saveExpoOnSheet(updatedExpo);
        notifyListeners();
      }
    }
  }

  Future<void> deleteExpoContact(String expoId, String contactId) async {
    final index = _expos.indexWhere((e) => e.id == expoId);
    if (index != -1) {
      final currentExpo = _expos[index];
      final updatedContacts = currentExpo.contacts
          .where((c) => c.id != contactId)
          .toList();
      final updatedExpo = currentExpo.copyWith(contacts: updatedContacts);
      _expos[index] = updatedExpo;
      if (_selectedExpo?.id == expoId) {
        _selectedExpo = updatedExpo;
      }
      await _saveLocalExpos();
      _firestoreService.saveExpo(updatedExpo);
      notifyListeners();
    }
  }

  /// Check if an Expo contact already exists in Buyer CRM.
  Buyer? findBuyerForExpoContact(ExpoContact contact) {
    final cleanComp = contact.companyName.trim().toLowerCase();
    if (cleanComp.isNotEmpty) {
      final match = _buyers
          .where((b) => b.company.trim().toLowerCase() == cleanComp)
          .toList();
      if (match.isNotEmpty) return match.first;
    }
    for (final em in contact.emails) {
      final cleanEm = em.trim().toLowerCase();
      if (cleanEm.isNotEmpty && cleanEm.contains('@')) {
        final match = _buyers
            .where((b) => b.email.toLowerCase().contains(cleanEm))
            .toList();
        if (match.isNotEmpty) return match.first;
      }
    }
    return null;
  }

  /// Convert/Sync an Expo Contact into a Buyer Lead in the CRM & Daily Work Area
  Future<Buyer> convertExpoContactToBuyer(
    ExpoContact contact,
    ExpoItem expo,
  ) async {
    final existing = findBuyerForExpoContact(contact);
    if (existing != null) {
      return existing;
    }

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final bool isDomestic =
        contact.country.trim().toLowerCase().contains('india') ||
        contact.city.trim().toLowerCase().contains('mumbai') ||
        contact.city.trim().toLowerCase().contains('delhi') ||
        contact.city.trim().toLowerCase().contains('bangalore') ||
        contact.city.trim().toLowerCase().contains('ahmedabad');

    final List<String> notesParts = [];
    if (contact.personName.isNotEmpty || contact.personPosition.isNotEmpty) {
      notesParts.add(
        'Met: ${[contact.personName, contact.personPosition].where((s) => s.isNotEmpty).join(' - ')}',
      );
    }
    if (contact.venueAddress.isNotEmpty) {
      notesParts.add('Booth: ${contact.venueAddress}');
    }
    if (contact.companyDetails.isNotEmpty) {
      notesParts.add(contact.companyDetails);
    }

    final newBuyer = Buyer(
      id: '',
      srNo: 0,
      company: contact.companyName.trim(),
      website: contact.companyWebsite.trim(),
      email: contact.emails.join(', '),
      phone: contact.phoneNumbers.join(', '),
      connectionMethod: 'Expo - ${expo.name.trim()}',
      connectionDate: expo.expoDate.trim().isNotEmpty
          ? expo.expoDate.trim()
          : todayStr,
      firstEmailDate: '',
      nextDueDate: todayStr,
      clientReply: 'Pending',
      lastEmailDate: '',
      followupCount: 0,
      status: 'New',
      nextAction: 'First Email (Expo Lead)',
      notes: notesParts.join(' | '),
      marketType: isDomestic ? 'Domestic' : 'International',
    );

    await saveBuyer(newBuyer);
    final saved = findBuyerForExpoContact(contact) ?? newBuyer;
    return saved;
  }

  /// Batch sync all contacts from an Expo into Buyer CRM
  Future<int> batchSyncExpoContactsToBuyers(ExpoItem expo) async {
    int count = 0;
    for (final contact in expo.contacts) {
      final existing = findBuyerForExpoContact(contact);
      if (existing == null) {
        await convertExpoContactToBuyer(contact, expo);
        count++;
      }
    }
    return count;
  }

  /// Deduplicates buyers list by merging duplicate leads (company name, email, domain, phone)
  List<Buyer> _deduplicateBuyers(List<Buyer> input) {
    final List<Buyer> unique = [];
    for (final b in input) {
      final existingIndex = unique.indexWhere((u) => u.matchesDuplicate(b));
      if (existingIndex >= 0) {
        final existing = unique[existingIndex];

        // Merge emails
        String combinedEmail = existing.email;
        for (final em in Buyer.extractEmails(b.email)) {
          if (!combinedEmail.toLowerCase().contains(em.toLowerCase())) {
            combinedEmail = combinedEmail.isEmpty ? em : '$combinedEmail, $em';
          }
        }

        // Merge phone
        String combinedPhone = existing.phone;
        final newDigits = Buyer.cleanPhoneDigits(b.phone);
        if (newDigits.isNotEmpty &&
            !Buyer.cleanPhoneDigits(combinedPhone).contains(newDigits)) {
          combinedPhone = combinedPhone.isEmpty
              ? b.phone
              : '$combinedPhone, ${b.phone}';
        }

        // Merge notes
        String combinedNotes = existing.notes;
        if (b.notes.isNotEmpty && !combinedNotes.contains(b.notes)) {
          combinedNotes = combinedNotes.isEmpty
              ? b.notes
              : '$combinedNotes | ${b.notes}';
        }

        unique[existingIndex] = existing.copyWith(
          email: combinedEmail,
          phone: combinedPhone,
          website: existing.website.isEmpty ? b.website : existing.website,
          notes: combinedNotes,
        );
      } else {
        unique.add(b);
      }
    }
    return unique;
  }

  Future<void> loadBuyers({bool forceRefresh = false}) async {
    if (!_isBatchLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    } else {
      _errorMessage = null;
    }

    try {
      // 1. Try loading from Firestore first (0.1s real-time database)
      List<Buyer> firestoreBuyers = [];
      try {
        firestoreBuyers = await _firestoreService.fetchBuyers();
      } catch (e) {
        debugPrint('BuyerProvider: Firestore fetchBuyers note: $e');
      }

      if (firestoreBuyers.isNotEmpty && !forceRefresh) {
        _buyers = firestoreBuyers;
        _firestoreConnected = true;
      } else {
        // Optional fallback to local cache (and Google Sheet only if legacy sync enabled)
        if (_settings.enableLegacySheetSync) {
          final remote = await _apiService.fetchBuyers(
            forceRefresh: forceRefresh,
          );
          if (remote.isNotEmpty) {
            final local = await _loadLocalBuyers();
            List<Buyer> merged = List<Buyer>.from(remote);
            for (final localBuyer in local) {
              bool foundInRemote = remote.any(
                (r) =>
                    r.srNo == localBuyer.srNo ||
                    r.company.trim().toLowerCase() ==
                        localBuyer.company.trim().toLowerCase(),
              );
              if (!foundInRemote && localBuyer.company.trim().isNotEmpty) {
                merged.add(localBuyer);
              }
            }
            _buyers = _deduplicateBuyers(merged);
          } else {
            final local = await _loadLocalBuyers();
            _buyers = _deduplicateBuyers(local);
          }
        } else if (firestoreBuyers.isNotEmpty) {
          _buyers = firestoreBuyers;
          _firestoreConnected = true;
        } else {
          final local = await _loadLocalBuyers();
          _buyers = _deduplicateBuyers(local);
        }

        // AUTO-MIGRATE: If Firestore is empty but we have local buyers, upload them to Firestore!
        if (firestoreBuyers.isEmpty && _buyers.isNotEmpty) {
          debugPrint(
            'BuyerProvider: Auto-migrating ${_buyers.length} buyers to Firestore...',
          );
          await _firestoreService.batchSaveBuyers(_buyers);
        }
      }

      // Sort by srNo without mutating existing permanent document IDs!
      _buyers.sort((a, b) => a.srNo.compareTo(b.srNo));
      if (firestoreBuyers.isNotEmpty && !_settings.allFollowupsResetDone) {
        await _clearAllFollowupsBaselineIfNeeded();
      }
      _invalidateMetrics();
      await _saveLocalBuyers();
      _rebuildCaches();
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('BuyerProvider: loadBuyers error: $e');
      if (_buyers.isEmpty) {
        final local = await _loadLocalBuyers();
        if (local.isNotEmpty) {
          _buyers = local;
          _rebuildCaches();
        }
      }
    } finally {
      if (!_isBatchLoading) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void _rebuildCaches({bool preservePage = false}) {
    int savedPage = _currentPage;
    final query = _searchQuery.trim().toLowerCase();
    final cleanQuery = query
        .replaceAll('https://', '')
        .replaceAll('http://', '')
        .replaceAll('www.', '')
        .replaceAll(RegExp(r'/+$'), '')
        .trim();

    final queryDigits = query.replaceAll(RegExp(r'\D'), '');

    _filteredCache = [];
    _overdueCache = [];
    _followupTodayCache = [];
    _firstEmailCache = [];
    _allFollowupQueueCache = [];

    for (var b in _buyers) {
      final cleanWeb = b.website
          .toLowerCase()
          .replaceAll('https://', '')
          .replaceAll('http://', '')
          .replaceAll('www.', '')
          .replaceAll(RegExp(r'/+$'), '')
          .trim();
      final cleanCompany = b.company.toLowerCase();
      final cleanEmail = b.email.toLowerCase();
      final cleanId = b.id.toLowerCase();
      final cleanPhone = b.phone.toLowerCase();
      final phoneDigits = b.phone.replaceAll(RegExp(r'\D'), '');
      final cleanNotes = b.notes.toLowerCase();
      final srNoStr = b.srNo.toString();

      bool phoneMatch =
          cleanPhone.contains(query) ||
          (queryDigits.length >= 3 && phoneDigits.contains(queryDigits)) ||
          (queryDigits.length >= 3 &&
              phoneDigits.isNotEmpty &&
              queryDigits.contains(phoneDigits));

      bool matchesSearch =
          query.isEmpty ||
          cleanCompany.contains(query) ||
          (cleanQuery.isNotEmpty && cleanCompany.contains(cleanQuery)) ||
          cleanEmail.contains(query) ||
          b.website.toLowerCase().contains(query) ||
          (cleanQuery.isNotEmpty && cleanWeb.contains(cleanQuery)) ||
          (cleanQuery.isNotEmpty &&
              cleanWeb.isNotEmpty &&
              cleanQuery.contains(cleanWeb)) ||
          cleanId.contains(query) ||
          srNoStr == query ||
          phoneMatch ||
          cleanNotes.contains(query);

      if (!matchesSearch) continue;

      if (_statusFilter != 'All Statuses' && _statusFilter != 'All') {
        if (b.status != _statusFilter) continue;
      }
      if (_replyFilter != 'All Replies' && _replyFilter != 'All') {
        if (b.clientReply != _replyFilter) continue;
      }
      if (_marketFilter != 'All') {
        if (b.marketType.toLowerCase() != _marketFilter.toLowerCase()) continue;
      }
      if (_extraBuyerFilter != 'All') {
        switch (_extraBuyerFilter) {
          case 'Qualified':
            if (!b.isQualifiedLead) continue;
            break;
          case 'Lost':
            if (!b.isLostLead) continue;
            break;
          case 'NewThisMonth':
            final nowIst = IstSchedule.nowIst();
            final mKey = DateFormat('yyyy-MM').format(nowIst);
            final dt = Buyer.parseDate(
              b.createdAt.isNotEmpty ? b.createdAt : b.connectionDate,
            );
            if (dt == null || DateFormat('yyyy-MM').format(dt) != mKey) {
              continue;
            }
            break;
          case 'Contacted':
            if (!b.isContacted) continue;
            break;
          case 'Replied':
            if (!b.hasReply) continue;
            break;
          case 'DecisionMakers':
            if (b.contacts.isEmpty) continue;
            break;
        }
      }

      _filteredCache.add(b);

      // Category logic for Daily Work Area
      final bool isClosedLead = b.isInactiveForFollowup || b.hasReply;
      final bool isFollowupCandidate = b.isFollowupCandidate;

      if (!isClosedLead) {
        if (isFollowupCandidate) {
          // 1. Overdue Follow-ups (strictly past due)
          if (b.isOverdue()) {
            _overdueCache.add(b);
          } else if (b.isDueToday()) {
            // 2. Follow-ups Today (scheduled for today)
            _followupTodayCache.add(b);
          }
        } else {
          // 3. First Emails (Initial outreach only)
          _firstEmailCache.add(b);
        }
      }

      // 4. All Follow-up Queue
      if (!isClosedLead &&
          isFollowupCandidate &&
          b.nextDueDate.trim().isNotEmpty) {
        _allFollowupQueueCache.add(b);
      }
    }

    _sortFilteredCache();

    _displayedCount = pageSize;
    _overdueDisplayedCount = pageSize;
    _followupDisplayedCount = pageSize;
    _firstEmailDisplayedCount = pageSize;
    _allFollowupQueueDisplayedCount = pageSize;
    _filteredDisplayedCount = pageSize;

    if (preservePage && totalPages > 0) {
      _currentPage = savedPage.clamp(1, totalPages);
    } else {
      _currentPage = 1;
    }
  }

  // ── Page-based Pagination for All Importers Table ──
  int _rowsPerPage = 25; // Default 25 for fast 60fps scrolling
  int _currentPage = 1;

  int get rowsPerPage => _rowsPerPage;
  int get currentPage => _currentPage;

  int get totalPages {
    if (_filteredCache.isEmpty || _rowsPerPage <= 0) return 1;
    return (_filteredCache.length / _rowsPerPage).ceil();
  }

  int get startItemIndex {
    if (_filteredCache.isEmpty) return 0;
    if (_rowsPerPage <= 0) return 1;
    return (_currentPage - 1) * _rowsPerPage + 1;
  }

  int get endItemIndex {
    if (_filteredCache.isEmpty) return 0;
    if (_rowsPerPage <= 0) return _filteredCache.length;
    int end = _currentPage * _rowsPerPage;
    return end > _filteredCache.length ? _filteredCache.length : end;
  }

  List<Buyer> get pagedFilteredBuyers {
    if (_filteredCache.isEmpty) return [];
    if (_rowsPerPage <= 0) return _filteredCache;
    int start = (_currentPage - 1) * _rowsPerPage;
    if (start >= _filteredCache.length) {
      start = 0;
      _currentPage = 1;
    }
    int end = (start + _rowsPerPage).clamp(0, _filteredCache.length);
    return _filteredCache.sublist(start, end);
  }

  void setRowsPerPage(int count) {
    _rowsPerPage = count;
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int page) {
    int target = page.clamp(1, totalPages);
    if (_currentPage != target) {
      _currentPage = target;
      notifyListeners();
    }
  }

  void nextPage() {
    if (_currentPage < totalPages) {
      _currentPage++;
      notifyListeners();
    }
  }

  void previousPage() {
    if (_currentPage > 1) {
      _currentPage--;
      notifyListeners();
    }
  }

  // Paginated getters
  List<Buyer> get paginatedFilteredBuyers => pagedFilteredBuyers;
  List<Buyer> get paginatedOverdueBuyers =>
      _take(_overdueCache, _overdueDisplayedCount);
  List<Buyer> get paginatedFollowupTodayBuyers =>
      _take(_followupTodayCache, _followupDisplayedCount);
  List<Buyer> get paginatedFirstEmailBuyers =>
      _take(_firstEmailCache, _firstEmailDisplayedCount);
  List<Buyer> get paginatedAllFollowupQueueBuyers =>
      _take(_allFollowupQueueCache, _allFollowupQueueDisplayedCount);

  List<Buyer> _take(List<Buyer> list, int count) {
    int limit = count.clamp(0, list.length);
    return list.sublist(0, limit);
  }

  bool hasMore(List<Buyer> fullList) => _displayedCount < fullList.length;

  bool hasMoreCategory(String category) {
    switch (category) {
      case 'overdue':
        return _overdueDisplayedCount < _overdueCache.length;
      case 'followups':
        return _followupDisplayedCount < _followupTodayCache.length;
      case 'first_emails':
        return _firstEmailDisplayedCount < _firstEmailCache.length;
      case 'all_followup_queue':
        return _allFollowupQueueDisplayedCount < _allFollowupQueueCache.length;
      case 'filtered':
      default:
        return _filteredDisplayedCount < _filteredCache.length;
    }
  }

  void loadMoreCategory(String category) {
    final now = DateTime.now();
    if (_lastLoadMoreTime != null &&
        now.difference(_lastLoadMoreTime!).inMilliseconds < 200) {
      return;
    }
    _lastLoadMoreTime = now;

    bool updated = false;
    switch (category) {
      case 'overdue':
        if (_overdueDisplayedCount < _overdueCache.length) {
          _overdueDisplayedCount += pageSize;
          updated = true;
        }
        break;
      case 'followups':
        if (_followupDisplayedCount < _followupTodayCache.length) {
          _followupDisplayedCount += pageSize;
          updated = true;
        }
        break;
      case 'first_emails':
        if (_firstEmailDisplayedCount < _firstEmailCache.length) {
          _firstEmailDisplayedCount += pageSize;
          updated = true;
        }
        break;
      case 'all_followup_queue':
        if (_allFollowupQueueDisplayedCount < _allFollowupQueueCache.length) {
          _allFollowupQueueDisplayedCount += pageSize;
          updated = true;
        }
        break;
      case 'filtered':
      default:
        if (_filteredDisplayedCount < _filteredCache.length) {
          _filteredDisplayedCount += pageSize;
          _displayedCount = _filteredDisplayedCount;
          updated = true;
        }
        break;
    }

    if (updated) {
      notifyListeners();
    }
  }

  void loadMore() {
    loadMoreCategory('filtered');
    loadMoreCategory('overdue');
    loadMoreCategory('followups');
    loadMoreCategory('first_emails');
    loadMoreCategory('all_followup_queue');
  }

  // Raw Filtered Lists
  List<Buyer> get overdueBuyers => _overdueCache;
  List<Buyer> get followupTodayBuyers => _followupTodayCache;
  List<Buyer> get firstEmailBuyers => _firstEmailCache;
  List<Buyer> get allFollowupQueueBuyers => _allFollowupQueueCache;
  List<Buyer> get filteredBuyers => _filteredCache;

  // Specialized Getters for Kanban
  List<Buyer> get followup1Buyers =>
      _filteredCache.where((b) => b.status == 'Follow-up 1 Pending').toList();
  List<Buyer> get followupMultiBuyers => _filteredCache
      .where(
        (b) =>
            b.status.contains('Follow-up') && b.status != 'Follow-up 1 Pending',
      )
      .toList();
  List<Buyer> get convertedBuyers => _filteredCache
      .where(
        (b) => b.clientReply.toLowerCase() == 'yes' || b.status == 'Converted',
      )
      .toList();

  // Metrics
  int get totalBuyersCount => _buyers.length;
  int get maxSrNo => _buyers.isEmpty
      ? 0
      : _buyers.map((b) => b.srNo).reduce((a, b) => a > b ? a : b);

  int get maxBuyerIdNumber {
    int maxNum = maxSrNo;
    for (final b in _buyers) {
      final m = RegExp(r'^AF-(\d+)$').firstMatch(b.id.trim());
      if (m != null) {
        final parsed = int.tryParse(m.group(1) ?? '') ?? 0;
        if (parsed > maxNum) maxNum = parsed;
      }
    }
    return maxNum;
  }

  int get dueTodayCount => _buyers.where((b) => b.isStrictlyDueToday()).length;
  int get firstEmailCount => _buyers
      .where(
        (b) =>
            (b.followupCount == 0 && b.firstEmailDate.trim().isEmpty) ||
            b.status == 'New' ||
            b.status == 'First Email Pending',
      )
      .length;
  int get todayFollowupCount =>
      _buyers.where((b) => b.isStrictlyDueToday()).length;
  int get activeFollowupCount => _buyers
      .where(
        (b) =>
            b.followupCount > 0 ||
            b.firstEmailDate.trim().isNotEmpty ||
            b.status.contains('Follow-Up'),
      )
      .length;
  int get convertedCount => _buyers
      .where(
        (b) => b.clientReply.toLowerCase() == 'yes' || b.status == 'Converted',
      )
      .length;
  int get internationalCount => _buyers
      .where((b) => b.marketType.toLowerCase() == 'international')
      .length;
  int get domesticCount =>
      _buyers.where((b) => b.marketType.toLowerCase() == 'domestic').length;

  void setExtraBuyerFilter(String filter) {
    if (_extraBuyerFilter == filter) return;
    _extraBuyerFilter = filter;
    _rebuildCaches();
    notifyListeners();
  }

  void setFollowupViewFilter(String filter) {
    _followupViewFilter = filter;
    notifyListeners();
  }

  void setRfqStatusFilter(String filter) {
    _rfqStatusFilter = filter;
    notifyListeners();
  }

  void setQuotationStatusFilter(String filter) {
    _quotationStatusFilter = filter;
    notifyListeners();
  }

  void resetCompanyFilters() {
    _statusFilter = 'All Statuses';
    _replyFilter = 'All Replies';
    _extraBuyerFilter = 'All';
    _searchQuery = '';
    _rebuildCaches();
    notifyListeners();
  }

  /// Navigates to Company Database with optional clickable metric filters.
  void openCompanyDatabase({
    String? market,
    String status = 'All Statuses',
    String reply = 'All Replies',
    String extraFilter = 'All',
  }) {
    _activeTab = MainTab.allImporters;
    if (market != null) _marketFilter = market;
    _statusFilter = status;
    _replyFilter = reply;
    _extraBuyerFilter = extraFilter;
    _searchQuery = '';
    _rebuildCaches();
    notifyListeners();
  }

  /// Navigates to Follow-ups / Tasks & Planner filtered to overdue/due_today/upcoming/completed.
  void openFollowups({String filterTab = 'overdue', String? market}) {
    _activeTab = MainTab.dailyWorkArea;
    if (market != null) _marketFilter = market;
    _followupViewFilter = filterTab;
    _searchQuery = '';
    _rebuildCaches();
    notifyListeners();
  }

  void openRfqs({String statusFilter = 'Active', String? market}) {
    _activeTab = MainTab.rfqs;
    if (market != null) _marketFilter = market;
    _rfqStatusFilter = statusFilter;
    notifyListeners();
  }

  void setSampleStageFilter(String stage) {
    if (_sampleStageFilter == stage) return;
    _sampleStageFilter = stage;
    notifyListeners();
  }

  void openSamples({String stageFilter = 'All', String? market}) {
    _activeTab = MainTab.samples;
    if (market != null) _marketFilter = market;
    _sampleStageFilter = stageFilter;
    notifyListeners();
  }

  void openQuotations({String statusFilter = 'Open', String? market}) {
    _activeTab = MainTab.quotations;
    if (market != null) _marketFilter = market;
    _quotationStatusFilter = statusFilter;
    notifyListeners();
  }

  void openContacts({String? market}) {
    _activeTab = MainTab.contacts;
    if (market != null) _marketFilter = market;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 150), () {
      _searchQuery = query;
      _rebuildCaches();
      notifyListeners();
    });
  }

  void setStatusFilter(String filter) {
    if (_statusFilter == filter) return;
    _statusFilter = filter;
    _rebuildCaches();
    notifyListeners();
  }

  static final DateTime _modernRolloutCutoff = DateTime(2026, 12, 1);

  void _sortFilteredCache() {
    if (_sortOrder == 'sr_no') {
      _filteredCache.sort((a, b) => a.srNo.compareTo(b.srNo));
      return;
    }

    DateTime? recentDateOf(Buyer b) {
      final raw = b.createdAt.trim().isNotEmpty
          ? b.createdAt
          : b.connectionDate;
      final dt = Buyer.parseDate(raw);
      if (dt == null || dt.isBefore(_modernRolloutCutoff)) return null;
      return DateTime(dt.year, dt.month, dt.day);
    }

    _filteredCache.sort((a, b) {
      final da = recentDateOf(a);
      final db = recentDateOf(b);

      if (_sortOrder == 'latest_first') {
        if (da != null && db != null) {
          final cmp = db.compareTo(da);
          if (cmp != 0) return cmp;
          return b.srNo.compareTo(a.srNo);
        }
        if (da != null) return -1;
        if (db != null) return 1;
        return b.srNo.compareTo(a.srNo);
      }

      // Default: 'latest_last' -> older records first by srNo, recent additions at the end by (date, srNo)
      if (da != null && db != null) {
        final cmp = da.compareTo(db);
        if (cmp != 0) return cmp;
        return a.srNo.compareTo(b.srNo);
      }
      if (da != null) return 1;
      if (db != null) return -1;
      return a.srNo.compareTo(b.srNo);
    });
  }

  void setSortOrder(String order) {
    if (_sortOrder == order) return;
    _sortOrder = order;
    _rebuildCaches();
    notifyListeners();
  }

  void setReplyFilter(String filter) {
    if (_replyFilter == filter) return;
    _replyFilter = filter;
    _rebuildCaches();
    notifyListeners();
  }

  void setMarketFilter(String market) {
    if (_marketFilter == market) return;
    _marketFilter = market;
    _rebuildCaches();
    notifyListeners();
  }

  void toggleSelectBuyer(String id) {
    if (_selectedBuyerIds.contains(id)) {
      _selectedBuyerIds.remove(id);
    } else {
      _selectedBuyerIds.add(id);
    }
    notifyListeners();
  }

  void selectAllDueToday() {
    _selectedBuyerIds.clear();
    for (var b in _overdueCache) {
      _selectedBuyerIds.add(b.id);
    }
    for (var b in _followupTodayCache) {
      _selectedBuyerIds.add(b.id);
    }
    for (var b in _firstEmailCache) {
      _selectedBuyerIds.add(b.id);
    }
    notifyListeners();
  }

  void clearSelection() {
    _selectedBuyerIds.clear();
    notifyListeners();
  }

  Future<bool> markEmailSent(String buyerId, {Buyer? targetBuyer}) async {
    int index = -1;
    final cleanId = buyerId.trim().toLowerCase();
    final srNoInt = int.tryParse(
      cleanId.replaceAll('af-', '').replaceAll(RegExp(r'^0+'), ''),
    );

    // 1. Match by numeric srNo (primary key)
    if (srNoInt != null && srNoInt > 0) {
      index = _buyers.indexWhere((b) => b.srNo == srNoInt);
    }
    // 2. Match by exact ID string
    if (index < 0) {
      index = _buyers.indexWhere((b) => b.id.toLowerCase() == cleanId);
    }
    // 3. Match by targetBuyer properties if provided
    if (index < 0 && targetBuyer != null) {
      if (targetBuyer.srNo > 0) {
        index = _buyers.indexWhere((b) => b.srNo == targetBuyer.srNo);
      }
      if (index < 0 && targetBuyer.id.isNotEmpty) {
        index = _buyers.indexWhere(
          (b) => b.id.toLowerCase() == targetBuyer.id.toLowerCase(),
        );
      }
      if (index < 0 && targetBuyer.company.trim().isNotEmpty) {
        index = _buyers.indexWhere(
          (b) =>
              b.company.trim().toLowerCase() ==
              targetBuyer.company.trim().toLowerCase(),
        );
      }
      if (index < 0 &&
          targetBuyer.email.trim().isNotEmpty &&
          targetBuyer.email.contains('@')) {
        index = _buyers.indexWhere(
          (b) =>
              b.email.trim().toLowerCase() ==
              targetBuyer.email.trim().toLowerCase(),
        );
      }
    }
    if (index < 0) return false;

    final existing = _buyers[index];
    final todayIst = IstSchedule.todayIst();
    final todayStr = DateFormat('yyyy-MM-dd').format(todayIst);
    final intervalDays = _settings.defaultFollowupDays > 0
        ? _settings.defaultFollowupDays
        : 4;
    final nextDueStr = Buyer.calculateNextDueDate(todayIst, intervalDays);

    final bool isInitialEmail = existing.firstEmailDate.trim().isEmpty;
    final int updatedCount = isInitialEmail ? 1 : existing.followupCount + 1;

    final updated = existing.copyWith(
      firstEmailDate: isInitialEmail ? todayStr : existing.firstEmailDate,
      lastEmailDate: todayStr,
      lastContactDate: todayStr,
      nextDueDate: nextDueStr,
      followupCount: updatedCount,
      status: isInitialEmail
          ? 'First Email Sent'
          : 'Follow-Up $updatedCount Sent',
    );

    _buyers[index] = updated;
    _invalidateMetrics();
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();

    await _firestoreService.saveBuyer(updated);
    if (_settings.enableLegacySheetSync) {
      await _apiService.saveBuyer(updated);
    }

    // Auto-log outreach in Activity Log
    await addActivity(
      CrmActivity(
        id: 'ACT-${DateTime.now().millisecondsSinceEpoch}-${existing.id}',
        buyerId: existing.id,
        companyName: existing.company,
        marketType: existing.marketType,
        type: existing.connectionMethod.toLowerCase().contains('linkedin')
            ? 'LinkedIn'
            : 'Email',
        outcome: 'Sent',
        date: todayStr,
        contactPerson: existing.primaryContactName,
        product: existing.primaryProduct,
        notes: isInitialEmail
            ? 'First outreach sent'
            : 'Follow-Up #$updatedCount sent',
        createdAt: IstSchedule.nowIst().toIso8601String(),
      ),
    );
    return true;
  }

  Future<bool> revertBuyer(Buyer oldBuyer) async {
    final index = _buyers.indexWhere(
      (b) => b.srNo == oldBuyer.srNo || b.id == oldBuyer.id,
    );
    if (index >= 0) {
      _buyers[index] = oldBuyer;
    } else {
      _buyers.add(oldBuyer);
    }
    _buyers.sort((a, b) => a.srNo.compareTo(b.srNo));
    _invalidateMetrics();
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();

    bool res = await _firestoreService.saveBuyer(oldBuyer);
    if (_settings.enableLegacySheetSync) {
      await _apiService.saveBuyer(oldBuyer);
    }
    return res;
  }

  Future<bool> batchProcessSelected({bool sendGmail = false}) async {
    if (_selectedBuyerIds.isEmpty) return false;

    _isLoading = true;
    notifyListeners();

    for (var id in _selectedBuyerIds.toList()) {
      await markEmailSent(id);
    }
    _selectedBuyerIds.clear();
    _isLoading = false;
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();
    return true;
  }

  Future<bool> batchProcessSelectedCustom(
    List<String> ids, {
    bool sendGmail = false,
  }) async {
    if (ids.isEmpty) return false;

    _isLoading = true;
    notifyListeners();

    for (var id in ids) {
      await markEmailSent(id);
    }
    _isLoading = false;
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();
    return true;
  }

  Future<bool> batchProcessBuyers(List<Buyer> buyers) async {
    if (buyers.isEmpty) return false;

    _isLoading = true;
    notifyListeners();

    for (var b in buyers) {
      await markEmailSent(b.id, targetBuyer: b);
    }
    _isLoading = false;
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();
    return true;
  }

  Future<bool> saveBuyer(Buyer buyer) async {
    // PRIMARY KEY = srNo. Match by srNo first (most reliable).
    int index = -1;
    if (buyer.srNo > 0) {
      index = _buyers.indexWhere((b) => b.srNo == buyer.srNo);
    }
    // Fallback: match by formatted id (e.g. AF-00150)
    if (index < 0 && buyer.id.isNotEmpty) {
      index = _buyers.indexWhere((b) => b.id == buyer.id);
    }

    bool isEditing = index >= 0;
    int dupIndex = -1;
    if (!isEditing) {
      dupIndex = _buyers.indexWhere((b) => buyer.matchesDuplicate(b));
    }

    Buyer targetBuyer = buyer;

    if (isEditing) {
      // Preserve the original srNo and id — they must never change on edit.
      targetBuyer = buyer.copyWith(
        id: _buyers[index].id,
        srNo: _buyers[index].srNo,
      );
      _buyers[index] = targetBuyer;
      _buyers.sort((a, b) => a.srNo.compareTo(b.srNo));
      _rebuildCaches(preservePage: true);
    } else if (dupIndex >= 0) {
      // Merge into existing buyer to prevent any duplicate creation!
      final existing = _buyers[dupIndex];
      String combinedEmail = existing.email;
      for (final em in Buyer.extractEmails(buyer.email)) {
        if (!combinedEmail.toLowerCase().contains(em.toLowerCase())) {
          combinedEmail = combinedEmail.isEmpty ? em : '$combinedEmail, $em';
        }
      }
      String combinedPhone = existing.phone;
      final newDigits = Buyer.cleanPhoneDigits(buyer.phone);
      if (newDigits.isNotEmpty &&
          !Buyer.cleanPhoneDigits(combinedPhone).contains(newDigits)) {
        combinedPhone = combinedPhone.isEmpty
            ? buyer.phone
            : '$combinedPhone, ${buyer.phone}';
      }
      String combinedNotes = existing.notes;
      if (buyer.notes.isNotEmpty && !combinedNotes.contains(buyer.notes)) {
        combinedNotes = combinedNotes.isEmpty
            ? buyer.notes
            : '$combinedNotes | ${buyer.notes}';
      }

      targetBuyer = existing.copyWith(
        email: combinedEmail,
        phone: combinedPhone,
        website: existing.website.isEmpty ? buyer.website : existing.website,
        notes: combinedNotes,
      );
      _buyers[dupIndex] = targetBuyer;
      _buyers.sort((a, b) => a.srNo.compareTo(b.srNo));
      _rebuildCaches(preservePage: true);
    } else {
      // New buyer — assign sequential srNo and monotonic AF-xxxxx ID (never collides with existing IDs).
      final nextSrNo =
          (maxSrNo > _buyers.length ? maxSrNo : _buyers.length) + 1;
      final nextIdNum = maxBuyerIdNumber + 1;
      targetBuyer = buyer.copyWith(
        id: Buyer.formatBuyerId(nextIdNum),
        srNo: nextSrNo,
        createdAt: buyer.createdAt.isNotEmpty
            ? buyer.createdAt
            : IstSchedule.todayKey(),
      );
      _buyers.add(targetBuyer);
      _buyers.sort((a, b) => a.srNo.compareTo(b.srNo));
      // Ensure filters never hide the newly created company
      _searchQuery = '';
      _statusFilter = 'All Statuses';
      _replyFilter = 'All Replies';
      _extraBuyerFilter = 'All';
      if (_marketFilter != 'All' &&
          _marketFilter.toLowerCase() != targetBuyer.marketType.toLowerCase()) {
        _marketFilter = targetBuyer.marketType;
      }
      _rebuildCaches(preservePage: false);
      _currentPage = _sortOrder == 'latest_first' ? 1 : totalPages;
    }
    _invalidateMetrics();
    await _saveLocalBuyers();
    notifyListeners();

    // 1. Primary save to Firebase Firestore
    bool res = await _firestoreService.saveBuyer(targetBuyer);

    // 2. Optional legacy Google Sheet sync only when explicitly enabled
    if (_settings.enableLegacySheetSync) {
      await _apiService.saveBuyer(targetBuyer);
    }
    return res;
  }

  Future<bool> deleteBuyer(String id) async {
    final match = _buyers.where((b) => b.id == id).toList();
    if (match.isEmpty) return false;
    final srNoToDelete = match.first.srNo;

    _buyers.removeWhere((b) => b.id == id || b.srNo == srNoToDelete);
    _selectedBuyerIds.remove(id);

    // Preserve existing permanent Firestore document IDs (do NOT renumber AF-xxxxx).
    _invalidateMetrics();
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();

    bool res = await _firestoreService.deleteBuyer(id);

    if (_settings.enableLegacySheetSync) {
      await _apiService.deleteBuyerBySrNo(srNoToDelete);
    }
    return res;
  }

  // ---------------------------------------------------------------------------
  // FORCE PUSH ALL LOCAL BUYERS TO GOOGLE SHEET
  // ---------------------------------------------------------------------------
  bool _isForceSyncing = false;
  int _forceSyncProgress = 0;
  int _forceSyncTotal = 0;

  bool get isForceSyncing => _isForceSyncing;
  int get forceSyncProgress => _forceSyncProgress;
  int get forceSyncTotal => _forceSyncTotal;

  /// Pushes ALL local buyers to Google Sheet one by one.
  /// Use this to recover buyers that are in local storage but not in the Sheet.
  Future<int> forcePushAllToSheet() async {
    if (_isForceSyncing) return 0;
    _isForceSyncing = true;
    _forceSyncProgress = 0;
    _forceSyncTotal = _buyers.length;
    notifyListeners();

    // 1. Send all in batch first via POST
    try {
      await _apiService.batchUpdateBuyersOnSheet(_buyers);
    } catch (e) {
      debugPrint('BuyerProvider: batchUpdateBuyersOnSheet error: $e');
    }

    int successCount = 0;
    for (int i = 0; i < _buyers.length; i++) {
      final buyer = _buyers[i];
      try {
        final ok = await _apiService.saveBuyer(buyer);
        if (ok) successCount++;
        _forceSyncProgress = i + 1;
        notifyListeners();
        // Delay to allow Apps Script to process each record cleanly
        await Future.delayed(const Duration(milliseconds: 150));
      } catch (e) {
        debugPrint(
          'BuyerProvider: forcePushAllToSheet error for ${buyer.company}: $e',
        );
      }
    }

    _isForceSyncing = false;
    _forceSyncProgress = 0;
    _forceSyncTotal = 0;
    notifyListeners();
    debugPrint(
      'BuyerProvider: forcePushAllToSheet complete — $successCount/${_buyers.length} pushed to Sheet.',
    );
    return successCount;
  }

  // ---------------------------------------------------------------------------
  // PRODUCT PRICE LIST & HISTORY STATE & METHODS
  // ---------------------------------------------------------------------------
  static const String _localPricesKey = 'amar_crm_local_prices';
  List<ProductPrice> _prices = [];
  List<PriceHistoryItem> _priceHistory = [];
  bool _isLoadingPrices = false;
  String _priceCategoryFilter = 'All';

  List<ProductPrice> get prices => _prices;
  List<PriceHistoryItem> get priceHistory => _priceHistory;
  bool get isLoadingPrices => _isLoadingPrices;
  String get priceCategoryFilter => _priceCategoryFilter;

  List<ProductPrice> get filteredPrices {
    if (_priceCategoryFilter == 'All') return _prices;
    return _prices
        .where(
          (p) =>
              p.category.trim().toLowerCase() ==
              _priceCategoryFilter.trim().toLowerCase(),
        )
        .toList();
  }

  void setPriceCategoryFilter(String category) {
    _priceCategoryFilter = category;
    notifyListeners();
  }

  Future<void> _saveLocalPrices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonStr = jsonEncode(
        _prices.map((p) => p.toJson()).toList(),
      );
      await prefs.setString(_localPricesKey, jsonStr);
    } catch (e) {
      debugPrint('BuyerProvider: Error saving local prices: $e');
    }
  }

  Future<void> loadPrices({bool forceRefresh = false}) async {
    _isLoadingPrices = true;
    _notify();
    try {
      List<ProductPrice> firestorePrices = [];
      try {
        firestorePrices = await _firestoreService.fetchPrices();
      } catch (e) {
        debugPrint('BuyerProvider: Firestore fetchPrices error: $e');
      }

      if (firestorePrices.isNotEmpty && !forceRefresh) {
        _prices = firestorePrices;
      } else {
        final remotePrices = await _apiService.fetchPrices();
        if (remotePrices.isNotEmpty) {
          _prices = remotePrices
              .map(
                (rp) => rp.currency.isEmpty || rp.currency.contains('USD')
                    ? rp.copyWith(currency: '₹ / kg')
                    : rp,
              )
              .toList();
        } else {
          final prefs = await SharedPreferences.getInstance();
          final String? jsonStr = prefs.getString(_localPricesKey);
          if (jsonStr != null && jsonStr.isNotEmpty) {
            final List<dynamic> decoded = jsonDecode(jsonStr);
            _prices = decoded
                .map(
                  (e) => ProductPrice.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList();
          } else {
            _prices = ApiService.getDefaultPrices();
          }
        }

        // Auto-migrate to Firestore
        if (firestorePrices.isEmpty && _prices.isNotEmpty) {
          _firestoreService.batchSavePrices(_prices);
        }
      }
      await _saveLocalPrices();
    } catch (e) {
      debugPrint('BuyerProvider: Error loading prices: $e');
    } finally {
      _isLoadingPrices = false;
      _notify();
    }
  }

  Future<void> resetToDefault20Prices() async {
    _isLoadingPrices = true;
    notifyListeners();
    try {
      _prices = ApiService.getDefaultPrices();
      await _saveLocalPrices();
      _firestoreService.batchSavePrices(_prices);
      await _apiService.saveWeeklyPrices(_prices, weekLabel: 'Daily Spot Rate');
      await loadPriceHistory();
    } catch (e) {
      debugPrint('BuyerProvider: resetToDefault20Prices error: $e');
    } finally {
      _isLoadingPrices = false;
      _notify();
    }
  }

  Future<void> loadPriceHistory() async {
    try {
      List<PriceHistoryItem> firestoreHistory = [];
      try {
        firestoreHistory = await _firestoreService.fetchPriceHistory();
      } catch (e) {
        debugPrint('BuyerProvider: Firestore fetchPriceHistory error: $e');
      }

      if (firestoreHistory.isNotEmpty) {
        _priceHistory = firestoreHistory;
      } else {
        final history = await _apiService.fetchPriceHistory();
        if (history.isNotEmpty) {
          _priceHistory = history;
          _firestoreService.batchSavePriceHistory(history);
        }
      }
      _notify();
    } catch (e) {
      debugPrint('BuyerProvider: Error loading price history: $e');
    }
  }

  /// Save or update a single product price (instant Google Sheet sync + PriceHistory upsert)
  Future<bool> saveProductPrice(ProductPrice price, {String? weekLabel}) async {
    final idx = _prices.indexWhere((p) => p.id == price.id);
    if (idx >= 0) {
      _prices[idx] = price;
    } else {
      _prices.add(price);
    }
    await _saveLocalPrices();
    notifyListeners();

    _firestoreService.savePrice(price);
    final ok = await _apiService.saveProductPrice(price, weekLabel: weekLabel);
    await loadPriceHistory();
    return ok;
  }

  /// Delete a product price from Google Sheet and local state
  Future<bool> deleteProductPrice(String productId) async {
    _prices.removeWhere((p) => p.id == productId);
    await _saveLocalPrices();
    notifyListeners();

    _firestoreService.deletePrice(productId);
    final ok = await _apiService.deleteProductPrice(productId);
    await loadPriceHistory();
    return ok;
  }

  Future<bool> updateWeeklyPrices(
    List<ProductPrice> updatedPrices, {
    String? weekLabel,
  }) async {
    _prices = List.from(updatedPrices);
    await _saveLocalPrices();
    notifyListeners();

    final ok = await _apiService.saveWeeklyPrices(
      updatedPrices,
      weekLabel: weekLabel,
    );
    if (ok) {
      await loadPriceHistory();
    }
    return ok;
  }

  // ------------------------------------------------------------------
  // FOB & CIF EXPORT CALCULATOR STATE & PERSISTENCE
  // ------------------------------------------------------------------
  double _usdRate = 88.00;
  bool _is40Hc = true;
  double _profitMarginInr = 10.00;
  String _destinationPort = 'Hai Phong (Vietnam)';
  double _seaFreightUsd = 350.00;
  double _marineInsuranceInr = 2950.00;
  String _selectedProductCode = 'WO-01';

  double get usdRate => _usdRate;
  bool get is40Hc => _is40Hc;
  double get profitMarginInr => _profitMarginInr;
  String get destinationPort => _destinationPort;
  double get seaFreightUsd => _seaFreightUsd;
  double get marineInsuranceInr => _marineInsuranceInr;
  String get selectedProductCode => _selectedProductCode;

  static const String _prefUsdRateKey = 'amar_crm_fob_usd_rate_v2';
  static const String _prefIs40HcKey = 'amar_crm_fob_is40hc_v2';
  static const String _prefMarginKey = 'amar_crm_fob_margin_v2';
  static const String _prefPortKey = 'amar_crm_fob_port_v2';
  static const String _prefFreightKey = 'amar_crm_fob_freight_v2';
  static const String _prefInsuranceKey = 'amar_crm_fob_insurance_v2';
  static const String _prefProductCodeKey = 'amar_crm_fob_prod_code_v2';

  Future<void> loadCalculatorSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_prefUsdRateKey)) {
        final val = prefs.getDouble(_prefUsdRateKey);
        if (val != null && val > 0) _usdRate = val;
      }
      if (prefs.containsKey(_prefIs40HcKey)) {
        _is40Hc = prefs.getBool(_prefIs40HcKey) ?? true;
      }
      if (prefs.containsKey(_prefMarginKey)) {
        final val = prefs.getDouble(_prefMarginKey);
        if (val != null) _profitMarginInr = val;
      }
      if (prefs.containsKey(_prefPortKey)) {
        _destinationPort =
            prefs.getString(_prefPortKey) ?? 'Hai Phong (Vietnam)';
      }
      if (prefs.containsKey(_prefFreightKey)) {
        final val = prefs.getDouble(_prefFreightKey);
        if (val != null && val >= 0) _seaFreightUsd = val;
      }
      if (prefs.containsKey(_prefInsuranceKey)) {
        final val = prefs.getDouble(_prefInsuranceKey);
        if (val != null && val >= 0) _marineInsuranceInr = val;
      }
      if (prefs.containsKey(_prefProductCodeKey)) {
        _selectedProductCode = prefs.getString(_prefProductCodeKey) ?? 'WO-01';
      }
      _notify();
    } catch (e) {
      debugPrint('Error loading calculator settings: $e');
    }
  }

  Future<void> saveCalculatorSettings({
    double? usdRate,
    bool? is40Hc,
    double? margin,
    String? port,
    double? freight,
    double? insurance,
    String? productCode,
    bool syncToSheet = false,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (usdRate != null && usdRate > 0) {
        _usdRate = usdRate;
        await prefs.setDouble(_prefUsdRateKey, usdRate);
      }
      if (is40Hc != null) {
        _is40Hc = is40Hc;
        await prefs.setBool(_prefIs40HcKey, is40Hc);
      }
      if (margin != null) {
        _profitMarginInr = margin;
        await prefs.setDouble(_prefMarginKey, margin);
      }
      if (port != null && port.isNotEmpty) {
        _destinationPort = port;
        await prefs.setString(_prefPortKey, port);
      }
      if (freight != null && freight >= 0) {
        _seaFreightUsd = freight;
        await prefs.setDouble(_prefFreightKey, freight);
      }
      if (insurance != null && insurance >= 0) {
        _marineInsuranceInr = insurance;
        await prefs.setDouble(_prefInsuranceKey, insurance);
      }
      if (productCode != null && productCode.isNotEmpty) {
        _selectedProductCode = productCode;
        await prefs.setString(_prefProductCodeKey, productCode);
      }
      notifyListeners();

      if (syncToSheet) {
        await _apiService.syncCalculatorInputs(
          usdRate: _usdRate,
          destinationPort: _destinationPort,
          freight: _seaFreightUsd,
          insurance: _marineInsuranceInr,
          margin: _profitMarginInr,
        );
      }
    } catch (e) {
      debugPrint('Error saving calculator settings: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // ADDITIVE CRM MODULES: ACTIVITIES, RFQS, QUOTATIONS, PLANNER TASKS, SETTINGS
  // ---------------------------------------------------------------------------
  static const String _localActivitiesKey = 'amar_crm_local_activities_v1';
  static const String _localRfqsKey = 'amar_crm_local_rfqs_v1';
  static const String _localSamplesKey = 'amar_crm_local_samples_v1';
  static const String _localQuotationsKey = 'amar_crm_local_quotations_v1';
  static const String _localTasksKey = 'amar_crm_local_tasks_v1';
  static const String _localSettingsKey = 'amar_crm_local_settings_v1';

  Future<void> _saveLocalJsonList(
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(items));
    } catch (e) {
      debugPrint('BuyerProvider: Error saving $key: $e');
    }
  }

  Future<List<T>> _loadLocalJsonList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List;
        return decoded
            .map((e) => fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (e) {
      debugPrint('BuyerProvider: Error loading $key: $e');
    }
    return [];
  }

  Future<void> loadActivities() async {
    final remote = await _firestoreService.fetchActivities();
    if (remote.isNotEmpty) {
      _activities = remote;
      await _saveLocalJsonList(
        _localActivitiesKey,
        _activities.map((e) => e.toJson()).toList(),
      );
    } else {
      _activities = await _loadLocalJsonList(
        _localActivitiesKey,
        CrmActivity.fromJson,
      );
    }
    _invalidateMetrics();
    _notify();
  }

  Future<bool> addActivity(CrmActivity activity) async {
    final withId = activity.id.isEmpty
        ? CrmActivity(
            id: 'ACT-${DateTime.now().millisecondsSinceEpoch}',
            buyerId: activity.buyerId,
            companyName: activity.companyName,
            marketType: activity.marketType,
            type: activity.type,
            outcome: activity.outcome,
            date: activity.date.isNotEmpty
                ? activity.date
                : IstSchedule.todayKey(),
            contactPerson: activity.contactPerson,
            product: activity.product,
            notes: activity.notes,
            createdAt: IstSchedule.nowIst().toIso8601String(),
          )
        : activity;
    _activities.insert(0, withId);

    // Update linked buyer callsMade / lastContactDate / reply if applicable
    if (withId.buyerId.isNotEmpty) {
      final bIdx = _buyers.indexWhere((b) => b.id == withId.buyerId);
      if (bIdx >= 0) {
        final existing = _buyers[bIdx];
        final isCall = withId.type.toLowerCase() == 'call';
        final isReplied =
            withId.outcome.toLowerCase() == 'replied' ||
            withId.outcome.toLowerCase() == 'interested';
        final updatedBuyer = existing.copyWith(
          callsMade: isCall ? existing.callsMade + 1 : existing.callsMade,
          lastContactDate: withId.date,
          clientReply: isReplied ? 'Yes' : existing.clientReply,
          status: isReplied ? 'Replied' : existing.status,
        );
        _buyers[bIdx] = updatedBuyer;
        _rebuildCaches(preservePage: true);
        await _saveLocalBuyers();
        await _firestoreService.saveBuyer(updatedBuyer);
      }
    }

    _invalidateMetrics();
    await _saveLocalJsonList(
      _localActivitiesKey,
      _activities.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    return _firestoreService.saveActivity(withId);
  }

  Future<bool> deleteActivity(String id) async {
    _activities.removeWhere((a) => a.id == id);
    _invalidateMetrics();
    await _saveLocalJsonList(
      _localActivitiesKey,
      _activities.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    return _firestoreService.deleteActivity(id);
  }

  Future<void> loadRfqs() async {
    final remote = await _firestoreService.fetchRfqs();
    if (remote.isNotEmpty) {
      _rfqs = remote;
      await _saveLocalJsonList(
        _localRfqsKey,
        _rfqs.map((e) => e.toJson()).toList(),
      );
    } else {
      _rfqs = await _loadLocalJsonList(_localRfqsKey, RfqItem.fromJson);
    }
    _invalidateMetrics();
    _notify();
  }

  Future<bool> saveRfq(RfqItem rfq) async {
    final target = rfq.id.isEmpty
        ? rfq.copyWith(
            id: 'RFQ-${DateTime.now().millisecondsSinceEpoch}',
            createdAt: rfq.createdAt.isNotEmpty
                ? rfq.createdAt
                : IstSchedule.todayKey(),
          )
        : rfq;
    final idx = _rfqs.indexWhere((r) => r.id == target.id);
    if (idx >= 0) {
      _rfqs[idx] = target;
    } else {
      _rfqs.insert(0, target);
    }
    _invalidateMetrics();
    await _saveLocalJsonList(
      _localRfqsKey,
      _rfqs.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    return _firestoreService.saveRfq(target);
  }

  Future<bool> deleteRfq(String id) async {
    _rfqs.removeWhere((r) => r.id == id);
    _invalidateMetrics();
    await _saveLocalJsonList(
      _localRfqsKey,
      _rfqs.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    return _firestoreService.deleteRfq(id);
  }

  // ---------------------------------------------------------------------------
  // SAMPLES TRACKER (BROKER / PROCESS HOUSE SOURCE -> BUYER DISPATCH -> FOLLOW-UP)
  // ---------------------------------------------------------------------------
  List<SampleDispatch> get overdueSamples =>
      _samples.where((s) => s.isOverdue()).toList();

  List<SampleDispatch> get dueTodaySamples =>
      _samples.where((s) => s.isDueToday()).toList();

  int get sampleFollowupAlertCount =>
      _samples.where((s) => s.needsFollowupNow).length;

  /// Distinct saved Brokers / Process Houses / Suppliers across all sample lines.
  List<({String name, String type, String phone})> get distinctSampleSources {
    final seen = <String>{};
    final out = <({String name, String type, String phone})>[];
    for (final s in _samples) {
      for (final item in s.effectiveItems) {
        final key = item.supplierName.trim().toLowerCase();
        if (key.isEmpty || seen.contains(key)) continue;
        seen.add(key);
        out.add((
          name: item.supplierName.trim(),
          type: item.sourceType,
          phone: item.supplierPhone.trim(),
        ));
      }
    }
    return out;
  }

  String _nextSampleCode() {
    int maxNum = 0;
    for (final s in _samples) {
      final m = RegExp(r'SMP-(\d+)').firstMatch(s.sampleCode);
      if (m != null) {
        final v = int.tryParse(m.group(1)!) ?? 0;
        if (v > maxNum) maxNum = v;
      }
    }
    final next = maxNum + 1;
    return 'SMP-${next.toString().padLeft(4, '0')}';
  }

  Future<void> loadSamples() async {
    final remote = await _firestoreService.fetchSamples();
    if (remote.isNotEmpty) {
      _samples = remote;
      await _saveLocalJsonList(
        _localSamplesKey,
        _samples.map((e) => e.toJson()).toList(),
      );
    } else {
      _samples = await _loadLocalJsonList(
        _localSamplesKey,
        SampleDispatch.fromJson,
      );
    }
    _notify();
  }

  Future<bool> saveSample(
    SampleDispatch sample, {
    bool logActivity = true,
  }) async {
    final today = IstSchedule.todayKey();
    final isNew = sample.id.isEmpty;
    final previous = isNew
        ? null
        : _samples.where((s) => s.id == sample.id).firstOrNull;

    final resolvedCode = sample.sampleCode.trim().isNotEmpty
        ? sample.sampleCode.trim()
        : _nextSampleCode();

    final resolvedDispatch =
        (sample.stage == 'Dispatched' ||
                sample.stage == 'Delivered' ||
                sample.stage == 'Re-Sample') &&
            sample.dispatchDate.trim().isEmpty
        ? today
        : sample.dispatchDate.trim();

    final resolvedExpected = sample.expectedDeliveryDate.trim().isNotEmpty
        ? sample.expectedDeliveryDate.trim()
        : SampleDispatch.calculateExpectedDeliveryDate(
            dispatchDate: resolvedDispatch,
            marketType: sample.marketType,
            location: sample.destinationLocation,
          );

    final resolvedDelivery =
        sample.stage == 'Delivered' && sample.deliveryDate.trim().isEmpty
        ? today
        : sample.deliveryDate.trim();

    final resolvedNextDue = sample.nextFollowupDate.trim().isNotEmpty
        ? sample.nextFollowupDate.trim()
        : SampleDispatch.calculateNextFollowupDate(
            stage: sample.stage,
            takenDate: sample.takenDate.trim().isNotEmpty
                ? sample.takenDate.trim()
                : today,
            dispatchDate: resolvedDispatch,
            deliveryDate: resolvedDelivery,
            marketType: sample.marketType,
            location: sample.destinationLocation,
            trialDays: sample.trialFollowupDays,
          );

    final normalizedItems = sample.effectiveItems;
    final firstItem = normalizedItems.isNotEmpty ? normalizedItems.first : null;

    final target = sample.copyWith(
      id: isNew ? 'SMP-${DateTime.now().millisecondsSinceEpoch}' : sample.id,
      sampleCode: resolvedCode,
      items: normalizedItems,
      productName: firstItem != null
          ? firstItem.productName
          : sample.productName,
      productSource: firstItem != null
          ? firstItem.productSource
          : sample.productSource,
      sampleWeight: firstItem != null
          ? firstItem.sampleWeight
          : sample.sampleWeight,
      sourceType: firstItem != null ? firstItem.sourceType : sample.sourceType,
      sourcePartyName: firstItem != null
          ? firstItem.supplierName
          : sample.sourcePartyName,
      sourcePartyPhone: firstItem != null
          ? firstItem.supplierPhone
          : sample.sourcePartyPhone,
      sourceLotOrSpec: firstItem != null
          ? firstItem.lotOrSpec
          : sample.sourceLotOrSpec,
      sourceRate: firstItem != null ? firstItem.rate : sample.sourceRate,
      takenDate: sample.takenDate.trim().isNotEmpty
          ? sample.takenDate.trim()
          : today,
      dispatchDate: resolvedDispatch,
      expectedDeliveryDate: resolvedExpected,
      deliveryDate: resolvedDelivery,
      nextFollowupDate: resolvedNextDue,
      createdAt: sample.createdAt.trim().isNotEmpty
          ? sample.createdAt.trim()
          : today,
    );

    final idx = _samples.indexWhere((s) => s.id == target.id);
    if (idx >= 0) {
      _samples[idx] = target;
    } else {
      _samples.insert(0, target);
    }

    await _saveLocalJsonList(
      _localSamplesKey,
      _samples.map((e) => e.toJson()).toList(),
    );
    notifyListeners();

    final ok = await _firestoreService.saveSample(target);

    if (logActivity && (isNew || previous?.stage != target.stage)) {
      final lineDesc = target.effectiveItems
          .map(
            (it) =>
                '${it.productName} (${it.sampleWeight}'
                '${it.rate.isNotEmpty ? ', Rate: ${it.rate}' : ''}'
                '${it.supplierName.isNotEmpty ? ', From: ${it.supplierName}' : ''})',
          )
          .join(' | ');
      await addActivity(
        CrmActivity(
          id: '',
          buyerId: target.buyerId,
          companyName: target.companyName,
          marketType: target.marketType,
          type: 'Sample',
          outcome: target.stage,
          date: today,
          contactPerson: target.contactPerson,
          product: target.productsHeadline,
          notes:
              '${target.sampleCode}: $lineDesc'
              '${target.trackingNumber.isNotEmpty ? ' • AWB: ${target.trackingNumber}' : ''}',
        ),
      );
    }

    return ok;
  }

  Future<bool> deleteSample(String id) async {
    _samples.removeWhere((s) => s.id == id);
    await _saveLocalJsonList(
      _localSamplesKey,
      _samples.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    return _firestoreService.deleteSample(id);
  }

  Future<void> loadQuotations() async {
    final remote = await _firestoreService.fetchQuotations();
    if (remote.isNotEmpty) {
      _quotations = remote;
      await _saveLocalJsonList(
        _localQuotationsKey,
        _quotations.map((e) => e.toJson()).toList(),
      );
    } else {
      _quotations = await _loadLocalJsonList(
        _localQuotationsKey,
        QuotationOrder.fromJson,
      );
    }
    _invalidateMetrics();
    _notify();
  }

  Future<bool> saveQuotation(QuotationOrder quote) async {
    final computedInr = quote.inrValue > 0
        ? quote.inrValue
        : (quote.currency.toUpperCase() == 'USD'
              ? quote.amount * _settings.usdToInrRate
              : quote.amount);
    final target =
        (quote.id.isEmpty
                ? quote.copyWith(
                    id: 'QT-${DateTime.now().millisecondsSinceEpoch}',
                    quoteDate: quote.quoteDate.isNotEmpty
                        ? quote.quoteDate
                        : IstSchedule.todayKey(),
                  )
                : quote)
            .copyWith(inrValue: computedInr);

    final idx = _quotations.indexWhere((q) => q.id == target.id);
    if (idx >= 0) {
      _quotations[idx] = target;
    } else {
      _quotations.insert(0, target);
    }
    _invalidateMetrics();
    await _saveLocalJsonList(
      _localQuotationsKey,
      _quotations.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    return _firestoreService.saveQuotation(target);
  }

  Future<bool> deleteQuotation(String id) async {
    _quotations.removeWhere((q) => q.id == id);
    _invalidateMetrics();
    await _saveLocalJsonList(
      _localQuotationsKey,
      _quotations.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    return _firestoreService.deleteQuotation(id);
  }

  Future<void> loadPlannerTasks() async {
    final remote = await _firestoreService.fetchPlannerTasks();
    if (remote.isNotEmpty) {
      _plannerTasks = remote;
      await _saveLocalJsonList(
        _localTasksKey,
        _plannerTasks.map((e) => e.toJson()).toList(),
      );
    } else {
      _plannerTasks = await _loadLocalJsonList(
        _localTasksKey,
        PlannerTask.fromJson,
      );
    }
    _notify();
  }

  /// Schedules or updates a planner task, enforcing Asia/Kolkata work blocks and blocking lunch.
  Future<String?> savePlannerTask(PlannerTask task) async {
    final validationError = IstSchedule.validateTaskSlot(
      marketType: task.marketType,
      hour: task.startHour,
      minute: task.startMinute,
    );
    if (validationError != null) {
      return validationError;
    }

    final target = task.id.isEmpty
        ? task.copyWith(
            id: 'TSK-${DateTime.now().millisecondsSinceEpoch}',
            scheduledDate: task.scheduledDate.isNotEmpty
                ? task.scheduledDate
                : IstSchedule.todayKey(),
          )
        : task;
    final idx = _plannerTasks.indexWhere((t) => t.id == target.id);
    if (idx >= 0) {
      _plannerTasks[idx] = target;
    } else {
      _plannerTasks.insert(0, target);
    }
    await _saveLocalJsonList(
      _localTasksKey,
      _plannerTasks.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    await _firestoreService.savePlannerTask(target);
    return null;
  }

  Future<void> togglePlannerTaskStatus(String taskId) async {
    final idx = _plannerTasks.indexWhere((t) => t.id == taskId);
    if (idx < 0) return;
    final current = _plannerTasks[idx];
    final next = current.copyWith(
      status: current.isCompleted ? 'Pending' : 'Completed',
    );
    _plannerTasks[idx] = next;
    await _saveLocalJsonList(
      _localTasksKey,
      _plannerTasks.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    await _firestoreService.savePlannerTask(next);
  }

  Future<void> deletePlannerTask(String taskId) async {
    _plannerTasks.removeWhere((t) => t.id == taskId);
    await _saveLocalJsonList(
      _localTasksKey,
      _plannerTasks.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
    await _firestoreService.deletePlannerTask(taskId);
  }

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localRaw = prefs.getString(_localSettingsKey);
      if (localRaw != null && localRaw.isNotEmpty) {
        _settings = CrmSettings.fromJson(
          Map<String, dynamic>.from(jsonDecode(localRaw) as Map),
        );
      }
      final remote = await _firestoreService.fetchSettings();
      if (remote != null) {
        _settings = remote;
        _firestoreConnected = true;
        await prefs.setString(
          _localSettingsKey,
          jsonEncode(_settings.toJson()),
        );
      }
      _invalidateMetrics();
      _notify();
    } catch (e) {
      debugPrint('BuyerProvider: loadSettings error: $e');
    }
  }

  Future<bool> saveSettings(CrmSettings updated) async {
    _settings = updated;
    _invalidateMetrics();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localSettingsKey, jsonEncode(updated.toJson()));
    } catch (_) {}
    return _firestoreService.saveSettings(updated);
  }

  Future<bool> checkFirestoreConnection() async {
    final ok = await _firestoreService.checkConnection();
    _firestoreConnected = ok;
    notifyListeners();
    return ok;
  }

  Future<void> _clearAllFollowupsBaselineIfNeeded() async {
    if (_settings.allFollowupsResetDone) return;
    final updatedBuyers = <Buyer>[];

    for (int i = 0; i < _buyers.length; i++) {
      final b = _buyers[i];
      final isCompletedStatus = b.status.trim().toLowerCase() == 'completed';
      if (b.nextDueDate.trim().isNotEmpty || isCompletedStatus) {
        final updated = b.copyWith(
          nextDueDate: '',
          status: isCompletedStatus ? 'Contacted' : b.status,
        );
        _buyers[i] = updated;
        updatedBuyers.add(updated);
      }
    }

    if (updatedBuyers.isEmpty) {
      await saveSettings(
        _settings.copyWith(
          overdueBaselineCleared: true,
          allFollowupsResetDone: true,
        ),
      );
      return;
    }

    final committed = await _firestoreService.batchSaveBuyers(updatedBuyers);
    if (committed == updatedBuyers.length) {
      if (_settings.enableLegacySheetSync) {
        await _apiService.batchUpdateBuyersOnSheet(updatedBuyers);
      }
      await saveSettings(
        _settings.copyWith(
          overdueBaselineCleared: true,
          allFollowupsResetDone: true,
        ),
      );
    }
  }

  /// Clears all buyer follow-up dates across existing buyers (Overdue, Due Today, Upcoming = 0)
  /// without deleting any company records or blocking future manual follow-ups.
  Future<int> clearAllFollowups() async {
    final updatedBuyers = <Buyer>[];

    for (int i = 0; i < _buyers.length; i++) {
      final b = _buyers[i];
      final isCompletedStatus = b.status.trim().toLowerCase() == 'completed';
      if (b.nextDueDate.trim().isNotEmpty || isCompletedStatus) {
        final updated = b.copyWith(
          nextDueDate: '',
          status: isCompletedStatus ? 'Contacted' : b.status,
        );
        _buyers[i] = updated;
        updatedBuyers.add(updated);
      }
    }

    if (updatedBuyers.isEmpty) return 0;

    _invalidateMetrics();
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();

    final committed = await _firestoreService.batchSaveBuyers(updatedBuyers);
    if (committed == updatedBuyers.length &&
        (!_settings.allFollowupsResetDone ||
            !_settings.overdueBaselineCleared)) {
      await saveSettings(
        _settings.copyWith(
          overdueBaselineCleared: true,
          allFollowupsResetDone: true,
        ),
      );
    }
    if (_settings.enableLegacySheetSync) {
      await _apiService.batchUpdateBuyersOnSheet(updatedBuyers);
    }
    return updatedBuyers.length;
  }

  /// Reschedules all overdue follow-up candidates to today's IST date
  /// without deleting or renumbering any records.
  Future<int> rescheduleAllOverdueToToday() async {
    final todayStr = IstSchedule.todayKey();
    final updatedBuyers = <Buyer>[];

    for (int i = 0; i < _buyers.length; i++) {
      final b = _buyers[i];
      if (b.isOverdue()) {
        final updated = b.copyWith(nextDueDate: todayStr);
        _buyers[i] = updated;
        updatedBuyers.add(updated);
      }
    }

    if (updatedBuyers.isEmpty) return 0;

    _invalidateMetrics();
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();

    final committed = await _firestoreService.batchSaveBuyers(updatedBuyers);
    if (committed == updatedBuyers.length &&
        !_settings.overdueBaselineCleared) {
      await saveSettings(_settings.copyWith(overdueBaselineCleared: true));
    }
    if (_settings.enableLegacySheetSync) {
      await _apiService.batchUpdateBuyersOnSheet(updatedBuyers);
    }
    return updatedBuyers.length;
  }

  /// Clears explicit Qualified lead flags across existing buyers without deleting records.
  Future<int> resetQualifiedLeads() async {
    final updatedBuyers = <Buyer>[];

    for (int i = 0; i < _buyers.length; i++) {
      final b = _buyers[i];
      if (b.isQualifiedLead) {
        final nextStatus = b.status.toLowerCase() == 'qualified'
            ? 'Contacted'
            : b.status;
        final updated = b.copyWith(qualified: false, status: nextStatus);
        _buyers[i] = updated;
        updatedBuyers.add(updated);
      }
    }

    if (updatedBuyers.isEmpty) return 0;

    _invalidateMetrics();
    _rebuildCaches(preservePage: true);
    await _saveLocalBuyers();
    notifyListeners();

    await _firestoreService.batchSaveBuyers(updatedBuyers);
    if (_settings.enableLegacySheetSync) {
      await _apiService.batchUpdateBuyersOnSheet(updatedBuyers);
    }
    return updatedBuyers.length;
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
