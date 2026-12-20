import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';
import '../network/api_config.dart';
import '../network/ruvexi_api_client.dart';
import '../services/location_service.dart';

class ServiceItem {
  final String id;
  final String name;
  final String category;
  final double price;
  final double basePrice;
  final Map<String, double> branchPrices;
  final int durationMinutes;
  final int bufferMinutes;
  final String description;
  final bool popular;
  final bool isOnlineBookable;
  final bool isActive;

  ServiceItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    double? basePrice,
    Map<String, double>? branchPrices,
    required this.durationMinutes,
    this.bufferMinutes = 5,
    this.description = '',
    this.popular = false,
    this.isOnlineBookable = true,
    this.isActive = true,
  })  : basePrice = basePrice ?? price,
        branchPrices = branchPrices ?? const {};

  ServiceItem resolvedForBranch(String? branchId) {
    final resolved = (branchId != null && branchId.isNotEmpty && branchPrices.containsKey(branchId))
        ? branchPrices[branchId]!
        : basePrice;
    return ServiceItem(
      id: id,
      name: name,
      category: category,
      price: resolved,
      basePrice: basePrice,
      branchPrices: branchPrices,
      durationMinutes: durationMinutes,
      bufferMinutes: bufferMinutes,
      description: description,
      popular: popular,
      isOnlineBookable: isOnlineBookable,
      isActive: isActive,
    );
  }

  ServiceItem copyWith({
    String? id,
    String? name,
    String? category,
    double? price,
    double? basePrice,
    Map<String, double>? branchPrices,
    int? durationMinutes,
    int? bufferMinutes,
    String? description,
    bool? popular,
    bool? isOnlineBookable,
    bool? isActive,
  }) {
    return ServiceItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      basePrice: basePrice ?? this.basePrice,
      branchPrices: branchPrices ?? this.branchPrices,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      bufferMinutes: bufferMinutes ?? this.bufferMinutes,
      description: description ?? this.description,
      popular: popular ?? this.popular,
      isOnlineBookable: isOnlineBookable ?? this.isOnlineBookable,
      isActive: isActive ?? this.isActive,
    );
  }

  factory ServiceItem.fromJson(Map<String, dynamic> json, {String? branchId}) {
    final rawPrice = (json['price'] is num)
        ? (json['price'] as num).toDouble()
        : double.tryParse('${json['price']}') ?? 0.0;
    final rawBase = (json['basePrice'] is num)
        ? (json['basePrice'] as num).toDouble()
        : (double.tryParse('${json['basePrice']}') ?? rawPrice);
    final Map<String, double> bpMap = {};
    if (json['branchPrices'] is Map) {
      (json['branchPrices'] as Map).forEach((k, v) {
        final d = (v is num) ? v.toDouble() : double.tryParse('$v');
        if (d != null) bpMap[k.toString()] = d;
      });
    }
    final resolvedPrice = (branchId != null && branchId.isNotEmpty && bpMap.containsKey(branchId))
        ? bpMap[branchId]!
        : rawPrice;

    return ServiceItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Service').toString(),
      category: (json['category'] ?? 'Hair').toString(),
      price: resolvedPrice,
      basePrice: rawBase,
      branchPrices: bpMap,
      durationMinutes: (json['durationMinutes'] is num)
          ? (json['durationMinutes'] as num).toInt()
          : int.tryParse('${json['durationMinutes']}') ?? 45,
      bufferMinutes: (json['bufferMinutes'] is num) ? (json['bufferMinutes'] as num).toInt() : 5,
      description: (json['description'] ?? '').toString(),
      popular: json['popular'] == true,
      isOnlineBookable: json['isOnlineBookable'] != false,
      isActive: json['isActive'] != false,
    );
  }
}

class PackageItem {
  final String id;
  final String title;
  final String description;
  final double price;
  final double originalPrice;
  final List<String> servicesIncluded;

  PackageItem({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.originalPrice,
    required this.servicesIncluded,
  });
}

class Customer {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String gender;
  final String dateOfBirth;
  final int visitsCount;
  final double totalSpent;
  final int loyaltyPoints;
  final String membership;
  final String? formulaNotes;
  final String tag; // "Regular", "New", "Inactive"
  final String branchId;
  final String preferredStaff;
  final String assignedStaffId;
  final String loyaltyCardNumber;
  final int loyaltyStamps;
  final int loyaltyLifetimePoints;
  final String membershipPlanId;
  final String? membershipExpiresAt;

  Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    this.gender = "",
    this.dateOfBirth = "",
    required this.visitsCount,
    required this.totalSpent,
    this.loyaltyPoints = 0,
    this.membership = "Standard",
    this.formulaNotes,
    this.tag = "Regular",
    this.branchId = "",
    this.preferredStaff = "",
    this.assignedStaffId = "",
    this.loyaltyCardNumber = "",
    this.loyaltyStamps = 0,
    this.loyaltyLifetimePoints = 0,
    this.membershipPlanId = "",
    this.membershipExpiresAt,
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    final visits = (json['visitsCount'] ?? json['totalVisits'] ?? 0);
    final spent = (json['totalSpent'] ?? json['totalSpend'] ?? 0.0);
    final visitsInt = visits is num ? visits.toInt() : int.tryParse('$visits') ?? 0;
    final tagsRaw = json['tags'];
    String derivedTag = visitsInt <= 1 ? 'New' : 'Regular';
    if (tagsRaw is List && tagsRaw.isNotEmpty) {
      derivedTag = tagsRaw.first.toString();
    }
    return Customer(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Guest').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      gender: (json['gender'] ?? '').toString(),
      dateOfBirth: (json['birthday'] ?? json['dateOfBirth'] ?? json['dob'] ?? '').toString(),
      visitsCount: visitsInt,
      totalSpent: spent is num ? spent.toDouble() : double.tryParse('$spent') ?? 0.0,
      loyaltyPoints: (json['loyaltyPoints'] is num)
          ? (json['loyaltyPoints'] as num).toInt()
          : int.tryParse('${json['loyaltyPoints']}') ?? 0,
      membership: (json['vipTier'] ?? json['membership'] ?? 'Standard').toString(),
      formulaNotes: (json['formulaNotes'] ?? json['notes'])?.toString(),
      tag: derivedTag,
      branchId: (json['branchId'] ?? json['branch_id'] ?? '').toString(),
      preferredStaff: (json['preferredStaff'] ?? json['preferred_staff'] ?? '').toString(),
      assignedStaffId: (json['assignedStaffId'] ?? json['assigned_staff_id'] ?? '').toString(),
      loyaltyCardNumber: (json['loyaltyCardNumber'] ?? json['loyalty_card_number'] ?? '').toString(),
      loyaltyStamps: (json['loyaltyStamps'] is num)
          ? (json['loyaltyStamps'] as num).toInt()
          : int.tryParse('${json['loyaltyStamps'] ?? 0}') ?? 0,
      loyaltyLifetimePoints: (json['loyaltyLifetimePoints'] is num)
          ? (json['loyaltyLifetimePoints'] as num).toInt()
          : int.tryParse('${json['loyaltyLifetimePoints'] ?? 0}') ?? 0,
      membershipPlanId: (json['membershipPlanId'] ?? json['membership_plan_id'] ?? '').toString(),
      membershipExpiresAt: (json['membershipExpiresAt'] ?? json['membership_expires_at'])?.toString(),
    );
  }

  bool get hasActiveMembership {
    final m = membership.toLowerCase();
    return m.contains("gold") ||
        m.contains("silver") ||
        m.contains("platinum") ||
        m.contains("diamond") ||
        m.contains("vip") ||
        m.contains("prime") ||
        m.contains("elite") ||
        (m.contains("member") && !m.contains("standard"));
  }

  double get membershipDiscountPercent {
    final m = membership.toLowerCase();
    if (m.contains("diamond") || m.contains("vip")) return 20.0;
    if (m.contains("platinum")) return 15.0;
    if (m.contains("gold")) return 10.0;
    if (m.contains("silver")) return 5.0;
    if (m.contains("prime") || m.contains("elite") || m.contains("member")) return 10.0;
    return 0.0;
  }

  /// Returns days until the customer's next birthday (0 = today, 1..6 = within a week),
  /// or null if [dateOfBirth] is empty or unparseable.
  int? get daysUntilBirthday {
    final raw = dateOfBirth.trim();
    if (raw.isEmpty) return null;

    int? month;
    int? day;

    final isoMatch = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(raw);
    if (isoMatch != null) {
      month = int.tryParse(isoMatch.group(2)!);
      day = int.tryParse(isoMatch.group(3)!);
    } else {
      final dmyMatch = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{2,4})$').firstMatch(raw);
      if (dmyMatch != null) {
        day = int.tryParse(dmyMatch.group(1)!);
        month = int.tryParse(dmyMatch.group(2)!);
      } else {
        final mdMatch = RegExp(r'^(\d{1,2})[-/](\d{1,2})$').firstMatch(raw);
        if (mdMatch != null) {
          month = int.tryParse(mdMatch.group(1)!);
          day = int.tryParse(mdMatch.group(2)!);
        } else {
          const monthMap = {
            'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
            'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
          };
          final textMatch = RegExp(r'^(\d{1,2})\s+([A-Za-z]{3,})').firstMatch(raw);
          if (textMatch != null) {
            day = int.tryParse(textMatch.group(1)!);
            final key = textMatch.group(2)!.toLowerCase().substring(0, 3);
            month = monthMap[key];
          } else {
            final parsed = DateTime.tryParse(raw);
            if (parsed != null) {
              month = parsed.month;
              day = parsed.day;
            }
          }
        }
      }
    }

    if (month == null || day == null || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int safeDay(int year, int m, int d) {
      final maxDay = DateTime(year, m + 1, 0).day;
      return d > maxDay ? maxDay : d;
    }

    var nextBday = DateTime(today.year, month, safeDay(today.year, month, day));
    if (nextBday.isBefore(today)) {
      nextBday = DateTime(today.year + 1, month, safeDay(today.year + 1, month, day));
    }
    return nextBday.difference(today).inDays;
  }

  bool get hasUpcomingBirthday {
    final days = daysUntilBirthday;
    return days != null && days >= 0 && days < 7;
  }

  Customer copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? gender,
    String? dateOfBirth,
    int? visitsCount,
    double? totalSpent,
    int? loyaltyPoints,
    String? membership,
    String? formulaNotes,
    String? tag,
    String? branchId,
    String? preferredStaff,
    String? assignedStaffId,
    String? loyaltyCardNumber,
    int? loyaltyStamps,
    int? loyaltyLifetimePoints,
    String? membershipPlanId,
    String? membershipExpiresAt,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      visitsCount: visitsCount ?? this.visitsCount,
      totalSpent: totalSpent ?? this.totalSpent,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      membership: membership ?? this.membership,
      formulaNotes: formulaNotes ?? this.formulaNotes,
      tag: tag ?? this.tag,
      branchId: branchId ?? this.branchId,
      preferredStaff: preferredStaff ?? this.preferredStaff,
      assignedStaffId: assignedStaffId ?? this.assignedStaffId,
      loyaltyCardNumber: loyaltyCardNumber ?? this.loyaltyCardNumber,
      loyaltyStamps: loyaltyStamps ?? this.loyaltyStamps,
      loyaltyLifetimePoints: loyaltyLifetimePoints ?? this.loyaltyLifetimePoints,
      membershipPlanId: membershipPlanId ?? this.membershipPlanId,
      membershipExpiresAt: membershipExpiresAt ?? this.membershipExpiresAt,
    );
  }
}

class VisitServiceItem {
  final ServiceItem service;
  String staffId;
  String staffName;
  String status; // "confirmed", "in_service", "done"

  VisitServiceItem({
    required this.service,
    this.staffId = "",
    this.staffName = "",
    this.status = "in_service",
  });

  factory VisitServiceItem.fromJson(
    Map<String, dynamic> json, {
    String fallbackStaffId = "",
    String fallbackStaffName = "",
    String fallbackStatus = "in_service",
  }) {
    final srvId = (json['serviceId'] ?? json['id'] ?? '').toString();
    final srvName = (json['name'] ?? json['serviceName'] ?? 'Salon Service').toString();
    final srvPrice = (json['price'] is num)
        ? (json['price'] as num).toDouble()
        : double.tryParse('${json['price']}') ?? 0.0;
    final srvDur = (json['durationMinutes'] is num)
        ? (json['durationMinutes'] as num).toInt()
        : int.tryParse('${json['durationMinutes']}') ?? 45;
    return VisitServiceItem(
      service: ServiceItem(
        id: srvId,
        name: srvName,
        category: (json['category'] ?? 'Service').toString(),
        price: srvPrice,
        durationMinutes: srvDur,
      ),
      staffId: (json['staffId'] ?? json['staff_id'] ?? fallbackStaffId).toString(),
      staffName: (json['staffName'] ?? json['staff_name'] ?? fallbackStaffName).toString(),
      status: (json['status'] ?? fallbackStatus).toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (service.id.isNotEmpty) 'serviceId': service.id,
        'name': service.name,
        'price': service.price,
        'durationMinutes': service.durationMinutes,
        if (staffId.isNotEmpty) 'staffId': staffId,
        if (staffName.isNotEmpty) 'staffName': staffName,
        'status': status,
      };
}

class Appointment {
  final String id;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String serviceId;
  String serviceName;
  final String staffId;
  final String staffName;
  final DateTime time;
  int durationMinutes;
  double price;
  String status; // "In Service", "Confirmed", "Upcoming", "Completed", "Cancelled"
  final String notes;
  final String branchId;
  List<VisitServiceItem> visitServices;

  Appointment({
    required this.id,
    this.customerId = "",
    required this.customerName,
    this.customerPhone = "",
    this.serviceId = "",
    required this.serviceName,
    this.staffId = "",
    required this.staffName,
    required this.time,
    this.durationMinutes = 45,
    required this.price,
    required this.status,
    this.notes = "",
    this.branchId = "",
    List<VisitServiceItem>? visitServices,
  }) : visitServices = (visitServices != null && visitServices.isNotEmpty)
            ? visitServices
            : [
                VisitServiceItem(
                  service: ServiceItem(
                    id: serviceId,
                    name: serviceName,
                    category: 'Service',
                    price: price,
                    durationMinutes: durationMinutes,
                  ),
                  staffId: staffId,
                  staffName: staffName,
                  status: status == 'Completed' ? 'done' : 'in_service',
                ),
              ];

  factory Appointment.fromJson(Map<String, dynamic> json) {
    final dateStr = (json['date'] ?? '').toString().trim();
    final timeStr = (json['startTime'] ?? json['time'] ?? '11:00').toString().trim();
    DateTime parsedTime = DateTime.now();
    try {
      final baseDate = dateStr.isNotEmpty ? DateTime.parse(dateStr) : DateTime.now();
      final match = RegExp(r'^(\d{1,2}):(\d{2})(?:\s*(AM|PM))?', caseSensitive: false).firstMatch(timeStr);
      if (match != null) {
        int h = int.parse(match.group(1)!);
        final m = int.parse(match.group(2)!);
        final ampm = match.group(3)?.toUpperCase();
        if (ampm == 'PM' && h < 12) h += 12;
        if (ampm == 'AM' && h == 12) h = 0;
        parsedTime = DateTime(baseDate.year, baseDate.month, baseDate.day, h.clamp(0, 23), m.clamp(0, 59));
      } else {
        parsedTime = baseDate;
      }
    } catch (_) {
      parsedTime = DateTime.now();
    }

    final rawStatus = (json['status'] ?? 'confirmed').toString().toLowerCase().trim();
    String uiStatus = 'Confirmed';
    if (rawStatus == 'in_service' || rawStatus == 'in service') {
      uiStatus = 'In Service';
    } else if (rawStatus == 'completed') {
      uiStatus = 'Completed';
    } else if (rawStatus == 'cancelled') {
      uiStatus = 'Cancelled';
    } else if (rawStatus == 'upcoming' || rawStatus == 'pending' || rawStatus == 'scheduled') {
      uiStatus = 'Upcoming';
    }

    final staffIdVal = (json['staffId'] ?? json['staff_id'] ?? '').toString();
    final staffNameVal = (json['staffName'] ?? 'Stylist').toString();
    final rawList = json['servicesList'];
    final List<VisitServiceItem> parsedVisitServices = [];
    if (rawList is List) {
      for (final entry in rawList) {
        if (entry is Map) {
          parsedVisitServices.add(
            VisitServiceItem.fromJson(
              Map<String, dynamic>.from(entry),
              fallbackStaffId: staffIdVal,
              fallbackStaffName: staffNameVal,
              fallbackStatus: rawStatus == 'completed' ? 'done' : 'in_service',
            ),
          );
        }
      }
    }

    return Appointment(
      id: (json['id'] ?? '').toString(),
      customerId: (json['customerId'] ?? json['customer_id'] ?? '').toString(),
      customerName: (json['customerName'] ?? 'Guest').toString(),
      customerPhone: (json['customerPhone'] ?? '').toString(),
      serviceId: (json['serviceId'] ?? json['service_id'] ?? '').toString(),
      serviceName: (json['serviceName'] ?? 'Salon Service').toString(),
      staffId: staffIdVal,
      staffName: staffNameVal,
      time: parsedTime,
      durationMinutes: (json['durationMinutes'] is num)
          ? (json['durationMinutes'] as num).toInt()
          : int.tryParse('${json['durationMinutes']}') ?? 45,
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : double.tryParse('${json['price']}') ?? 0.0,
      status: uiStatus,
      notes: (json['notes'] ?? '').toString(),
      branchId: (json['branchId'] ?? json['branch_id'] ?? '').toString(),
      visitServices: parsedVisitServices,
    );
  }
}

class StaffMember {
  final String id;
  final String name;
  final String role;
  final String phone;
  final String email;
  final String branchId;
  bool isActive;
  bool isClockedIn;
  String checkInTime;
  int servicesCount;
  double serviceRevenue;
  double commissionRate;
  double? rating;
  int assignedServicesCount;
  final String systemRole;
  final String salaryType;
  final double baseSalary;
  final String payCycle;
  final String payoutUpi;
  final String clockedOutAt;
  final bool isOnline;
  final String presenceStatus;
  final bool outOfBounds;
  final bool signalLost;
  final bool? isWithinGeofence;
  final double? lastDistanceMeters;
  final String lastSeenAt;
  final String lastSeenLabel;
  final String leftGeofenceAt;
  final String leftGeofenceLabel;
  final bool geofenceActive;
  final int geofenceRadiusMeters;
  final bool canBillNow;
  final String presenceReason;

  StaffMember({
    required this.id,
    required this.name,
    required this.role,
    this.phone = "",
    this.email = "",
    this.branchId = "",
    this.isActive = true,
    this.isClockedIn = true,
    this.checkInTime = "--",
    this.servicesCount = 0,
    this.serviceRevenue = 0.0,
    this.commissionRate = 0.10,
    this.rating,
    this.assignedServicesCount = 0,
    this.systemRole = "SALON_STAFF",
    this.salaryType = "commission_only",
    this.baseSalary = 0.0,
    this.payCycle = "monthly",
    this.payoutUpi = "",
    this.clockedOutAt = "",
    this.isOnline = false,
    this.presenceStatus = "offline",
    this.outOfBounds = false,
    this.signalLost = false,
    this.isWithinGeofence,
    this.lastDistanceMeters,
    this.lastSeenAt = "",
    this.lastSeenLabel = "",
    this.leftGeofenceAt = "",
    this.leftGeofenceLabel = "",
    this.geofenceActive = false,
    this.geofenceRadiusMeters = 100,
    this.canBillNow = true,
    this.presenceReason = "",
  });

  String get staffName => name;
  double get todaySales => serviceRevenue;

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    final rawRate = (json['commissionRate'] is num)
        ? (json['commissionRate'] as num).toDouble()
        : double.tryParse('${json['commissionRate']}') ?? 10.0;
    final normalizedRate = rawRate > 1.0 ? rawRate / 100.0 : rawRate;
    final clockedIn = json['isClockedIn'] == true;
    final clockedAt = (json['clockedInAt'] ?? '').toString();
    final onlineVal = json.containsKey('isOnline') ? json['isOnline'] == true : clockedIn;
    final statusVal = (json['presenceStatus'] ?? (onlineVal ? 'online' : 'offline')).toString();

    return StaffMember(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Staff').toString(),
      role: (json['role'] ?? 'Stylist').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      branchId: (json['branchId'] ?? json['branch_id'] ?? '').toString(),
      isActive: json['isActive'] != false,
      isClockedIn: clockedIn,
      checkInTime: clockedAt.isNotEmpty ? clockedAt : (clockedIn ? 'Clocked In' : '--'),
      servicesCount: (json['totalServicesCompleted'] ?? json['todayServicesCount'] ?? 0) is num
          ? ((json['totalServicesCompleted'] ?? json['todayServicesCount'] ?? 0) as num).toInt()
          : 0,
      serviceRevenue: (json['todayRevenue'] is num)
          ? (json['todayRevenue'] as num).toDouble()
          : double.tryParse('${json['todayRevenue']}') ?? 0.0,
      commissionRate: normalizedRate,
      rating: (json['rating'] is num) ? (json['rating'] as num).toDouble() : null,
      assignedServicesCount: (json['todayServicesCount'] is num)
          ? (json['todayServicesCount'] as num).toInt()
          : 0,
      systemRole: (json['systemRole'] ?? json['system_role'] ?? '').toString(),
      salaryType: (json['salaryType'] ?? json['salary_type'] ?? 'commission_only').toString(),
      baseSalary: (json['baseSalary'] is num)
          ? (json['baseSalary'] as num).toDouble()
          : double.tryParse('${json['baseSalary'] ?? 0}') ?? 0.0,
      payCycle: (json['payCycle'] ?? json['pay_cycle'] ?? 'monthly').toString(),
      payoutUpi: (json['payoutUpi'] ?? json['payout_upi'] ?? '').toString(),
      clockedOutAt: (json['clockedOutAt'] ?? json['clocked_out_at'] ?? '').toString(),
      isOnline: onlineVal,
      presenceStatus: statusVal,
      outOfBounds: json['outOfBounds'] == true,
      signalLost: json['signalLost'] == true,
      isWithinGeofence: json['isWithinGeofence'] is bool ? json['isWithinGeofence'] as bool : null,
      lastDistanceMeters: (json['lastDistanceMeters'] is num)
          ? (json['lastDistanceMeters'] as num).toDouble()
          : double.tryParse('${json['lastDistanceMeters'] ?? ''}'),
      lastSeenAt: (json['lastSeenAt'] ?? '').toString(),
      lastSeenLabel: (json['lastSeenLabel'] ?? '').toString(),
      leftGeofenceAt: (json['leftGeofenceAt'] ?? '').toString(),
      leftGeofenceLabel: (json['leftGeofenceLabel'] ?? '').toString(),
      geofenceActive: json['geofenceActive'] == true,
      geofenceRadiusMeters: (json['geofenceRadiusMeters'] is num)
          ? (json['geofenceRadiusMeters'] as num).toInt()
          : int.tryParse('${json['geofenceRadiusMeters'] ?? 100}') ?? 100,
      canBillNow: json.containsKey('canBillNow') ? json['canBillNow'] == true : true,
      presenceReason: (json['presenceReason'] ?? '').toString(),
    );
  }
}

class InventoryItem {
  final String id;
  final String name;
  final String sizeVolume;
  final String category;
  int stock;
  int baselineStock;
  final int minAlert;
  final String unit;
  final double price;

  InventoryItem({
    required this.id,
    required this.name,
    required this.sizeVolume,
    required this.category,
    required this.stock,
    required this.minAlert,
    int? baselineStock,
    this.unit = "pcs",
    this.price = 0.0,
  }) : baselineStock = baselineStock ?? stock;

  int get stockPercentage {
    if (stock <= 0) return 0;
    if (baselineStock > 0) {
      final base = baselineStock >= stock ? baselineStock : stock;
      final pct = ((stock * 100) / base).round().clamp(0, 100);
      if ((stock * 100) < (base * 30) && pct >= 30) return 29;
      return pct;
    }
    if (minAlert > 0 && stock <= minAlert) {
      final denom = (minAlert * 4) > 0 ? (minAlert * 4) : 1;
      return ((stock * 100) / denom).round().clamp(1, 29);
    }
    return 100;
  }

  bool get isLowStock {
    if (stock <= 0) return true;
    if (baselineStock > 0) {
      return (stock * 100) < (baselineStock * 30);
    }
    return minAlert > 0 ? stock <= minAlert : false;
  }

  String get runningOutOfStockMessage {
    final unitLabel = unit.isNotEmpty ? unit : 'units';
    return '$name is running out of stock ($stockPercentage% left — $stock $unitLabel remaining)';
  }

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    final priceVal = json['retailPrice'] ?? json['sellingPrice'] ?? json['price'] ?? 0.0;
    final parsedStock = (json['currentStock'] is num)
        ? (json['currentStock'] as num).toInt()
        : int.tryParse('${json['currentStock']}') ?? 0;
    final parsedMin = (json['minThreshold'] is num)
        ? (json['minThreshold'] as num).toInt()
        : int.tryParse('${json['minThreshold']}') ?? 5;
    final rawBase = json['baselineStock'] ?? json['initialStock'];
    final parsedBase = (rawBase is num)
        ? rawBase.toInt()
        : int.tryParse('${rawBase ?? ''}');
    final effectiveBase = (parsedBase != null && parsedBase > 0)
        ? (parsedBase > parsedStock ? parsedBase : parsedStock)
        : (parsedStock <= parsedMin ? 0 : parsedStock);

    return InventoryItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Product').toString(),
      sizeVolume: (json['brand'] ?? json['usageType'] ?? 'Professional').toString(),
      category: (json['category'] ?? 'Hair Care').toString(),
      stock: parsedStock,
      minAlert: parsedMin,
      baselineStock: effectiveBase,
      unit: (json['unit'] ?? 'pcs').toString(),
      price: priceVal is num ? priceVal.toDouble() : double.tryParse('$priceVal') ?? 0.0,
    );
  }
}

class ExpenseItem {
  final String id;
  final String category;
  final double amount;
  final DateTime date;
  final String note;
  final String branchId;

  ExpenseItem({
    required this.id,
    required this.category,
    required this.amount,
    required this.date,
    this.note = "",
    this.branchId = "",
  });

  factory ExpenseItem.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate = DateTime.now();
    try {
      final raw = (json['date'] ?? '').toString();
      if (raw.isNotEmpty) parsedDate = DateTime.parse(raw);
    } catch (_) {}
    final title = (json['title'] ?? '').toString();
    final notes = (json['notes'] ?? '').toString();
    return ExpenseItem(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? 'Supplies').toString(),
      amount: (json['amount'] is num) ? (json['amount'] as num).toDouble() : double.tryParse('${json['amount']}') ?? 0.0,
      date: parsedDate,
      note: notes.isNotEmpty ? notes : title,
      branchId: (json['branchId'] ?? json['branch_id'] ?? '').toString(),
    );
  }
}

class OfferItem {
  final String id;
  final String title;
  final String description;
  final String validity;
  bool isActive;
  final double discountPercent;

  OfferItem({
    required this.id,
    required this.title,
    required this.description,
    required this.validity,
    this.isActive = true,
    this.discountPercent = 20,
  });
}

class CartItem {
  final ServiceItem? _service;
  final InventoryItem? product;
  final String? customName;
  final double? customPrice;
  final String type; // 'service' or 'product'
  String? staffId; // Assigned Stylist ID
  String? staffName; // Assigned Stylist Name
  int quantity;

  CartItem({
    ServiceItem? service,
    this.product,
    this.customName,
    this.customPrice,
    String? type,
    this.staffId,
    this.staffName,
    this.quantity = 1,
  })  : _service = service,
        type = type ?? (product != null ? 'product' : 'service');

  ServiceItem get service =>
      _service ??
      ServiceItem(
        id: product?.id ?? '',
        name: name,
        category: category,
        price: price,
        durationMinutes: 15,
      );

  bool get isProduct => type == 'product' || product != null;
  String get name => _service?.name ?? product?.name ?? customName ?? 'Item';
  double get price => _service?.price ?? product?.price ?? customPrice ?? 0.0;
  String get category => _service?.category ?? product?.category ?? 'General';
  String get id => _service?.id ?? product?.id ?? '';
}

class SalonSeat {
  final String id; // e.g., "S-1"
  bool isInUse;
  String? currentClientId;
  String? currentClientName;

  SalonSeat({
    required this.id,
    this.isInUse = false,
    this.currentClientId,
    this.currentClientName,
  });
}

class InSalonClient {
  final String id;
  final String customerName;
  final String phone;
  List<ServiceItem> services;
  List<VisitServiceItem> visitServices;
  String assignedStaff;
  String seatId; // e.g., "S-1" or "Waiting"
  final String checkInTime;
  int elapsedMinutes;
  String status; // "In Salon", "Waiting", "Completed"
  String notes;
  final String branchId;
  String? backendAppointmentId;

  InSalonClient({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.services,
    List<VisitServiceItem>? visitServices,
    required this.assignedStaff,
    required this.seatId,
    required this.checkInTime,
    this.elapsedMinutes = 5,
    this.status = "In Salon",
    this.notes = "",
    this.branchId = "",
    this.backendAppointmentId,
  }) : visitServices = (visitServices != null && visitServices.isNotEmpty)
            ? visitServices
            : services
                .map((s) => VisitServiceItem(
                      service: s,
                      staffName: assignedStaff,
                      status: "in_service",
                    ))
                .toList();

  String get servicesSummary => visitServices.isNotEmpty
      ? visitServices.map((v) => v.service.name).join(" + ")
      : services.map((s) => s.name).join(" + ");
  double get totalServiceAmount => visitServices.isNotEmpty
      ? visitServices.fold(0.0, (sum, v) => sum + v.service.price)
      : services.fold(0.0, (sum, s) => sum + s.price);
}

class SalonBranch {
  final String id;
  final String name;
  final String code;
  final String address;
  final String city;
  final String phone;
  final String email;
  final int chairs;
  final bool isActive;
  final String upiId;
  final String upiPayeeName;
  final String? billingMode;
  final String effectiveBillingMode;
  final double? latitude;
  final double? longitude;
  final int? geofenceRadiusMeters;
  final bool? geofenceEnabled;

  SalonBranch({
    required this.id,
    required this.name,
    this.code = "",
    this.address = "",
    this.city = "",
    this.phone = "",
    this.email = "",
    this.chairs = 6,
    this.isActive = true,
    this.upiId = "",
    this.upiPayeeName = "",
    this.billingMode,
    this.effectiveBillingMode = "",
    this.latitude,
    this.longitude,
    this.geofenceRadiusMeters,
    this.geofenceEnabled,
  });

  factory SalonBranch.fromJson(Map<String, dynamic> json) {
    final rawMode = json['billingMode']?.toString().trim();
    final rawLat = json['latitude'];
    final rawLng = json['longitude'];
    final rawRadius = json['geofenceRadiusMeters'];
    return SalonBranch(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Branch Studio').toString(),
      code: (json['code'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      chairs: (json['chairs'] is num)
          ? (json['chairs'] as num).toInt()
          : int.tryParse('${json['chairs']}') ?? 6,
      isActive: json['isActive'] != false,
      upiId: (json['upiId'] ?? '').toString(),
      upiPayeeName: (json['upiPayeeName'] ?? '').toString(),
      billingMode: (rawMode != null && rawMode.isNotEmpty) ? rawMode : null,
      effectiveBillingMode: (json['effectiveBillingMode'] ?? rawMode ?? '').toString(),
      latitude: (rawLat is num) ? rawLat.toDouble() : double.tryParse('${rawLat ?? ''}'),
      longitude: (rawLng is num) ? rawLng.toDouble() : double.tryParse('${rawLng ?? ''}'),
      geofenceRadiusMeters: (rawRadius is num)
          ? rawRadius.toInt()
          : int.tryParse('${rawRadius ?? ''}'),
      geofenceEnabled: json['geofenceEnabled'] is bool ? json['geofenceEnabled'] as bool : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'address': address,
    'city': city,
    'phone': phone,
    'email': email,
    'chairs': chairs,
    'isActive': isActive,
    'upiId': upiId,
    'upiPayeeName': upiPayeeName,
    if (billingMode != null && billingMode!.isNotEmpty) 'billingMode': billingMode,
    if (effectiveBillingMode.isNotEmpty) 'effectiveBillingMode': effectiveBillingMode,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    if (geofenceRadiusMeters != null) 'geofenceRadiusMeters': geofenceRadiusMeters,
    if (geofenceEnabled != null) 'geofenceEnabled': geofenceEnabled,
  };
}

class RuvexiAppState extends ChangeNotifier {
  final RuvexiApiClient api;

  String salonId = "";
  String salonSlug = "";
  String salonName = "";
  String salonLocation = "";
  String salonPhone = "";
  String salonGstin = "";
  String salonUpiId = "";
  int salonChairs = 6;
  double? salonLatitude;
  double? salonLongitude;
  int geofenceRadiusMeters = 100;
  bool geofenceEnabled = true;
  Map<String, dynamic> myGeofenceStatus = {};
  List<Map<String, dynamic>> staffPresenceEvents = [];
  LocationFix? lastLocationFix;
  String? lastGeofenceError;
  bool isGeofenceBusy = false;
  Timer? _heartbeatTimer;
  Timer? _presencePollTimer;
  Timer? _sessionRetryTimer;
  DateTime? _lastTokenRefreshAt;

  String get salonAddress => salonLocation;
  String get salonCity => activeBranch?.city ?? "";
  String get activeBranchName =>
      activeBranch?.name ??
      (branches.length > 1 && canSwitchBranch
          ? "All Branches"
          : (branches.isNotEmpty ? branches.first.name : ""));

  /// Parses backend ISO timestamps (including naive UTC strings missing 'Z') into local DateTime.
  static DateTime? parseBackendDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw.toLocal();
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    if (str.contains('T') &&
        !str.endsWith('Z') &&
        !RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(str)) {
      return DateTime.tryParse('${str}Z')?.toLocal();
    }
    return DateTime.tryParse(str)?.toLocal();
  }

  static bool isSameLocalDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  ServiceItem? _resolveCatalogService(String? candidateId, String name) {
    final cleanId = (candidateId ?? '').trim();
    if (cleanId.isNotEmpty && !cleanId.startsWith('apt_')) {
      for (final s in catalog) {
        if (s.id == cleanId) return s;
      }
    }
    final normName = name.trim().toLowerCase();
    if (normName.isEmpty) return null;
    for (final s in catalog) {
      if (s.name.trim().toLowerCase() == normName) return s;
    }
    return null;
  }

  InventoryItem? _resolveInventoryProduct(String? candidateId, String name) {
    final cleanId = (candidateId ?? '').trim();
    if (cleanId.isNotEmpty) {
      for (final item in inventory) {
        if (item.id == cleanId) return item;
      }
    }
    final normName = name.trim().toLowerCase();
    if (normName.isEmpty) return null;
    for (final item in inventory) {
      if (item.name.trim().toLowerCase() == normName) return item;
    }
    return null;
  }

  StaffMember? _resolveStaffMember(String? candidateId, String? name) {
    final cleanId = (candidateId ?? '').trim();
    if (cleanId.isNotEmpty) {
      final resolved = resolveStaffId(cleanId);
      for (final st in staff) {
        if (st.id == cleanId || st.id == resolved) return st;
      }
    }
    final normName = (name ?? '').trim().toLowerCase();
    if (normName.isEmpty) return null;
    for (final st in branchStaff) {
      if (st.name.trim().toLowerCase() == normName) return st;
    }
    for (final st in staff) {
      if (st.name.trim().toLowerCase() == normName) return st;
    }
    return null;
  }

  // Subscription state (fetched live from Railway — Combined Web + App packages)
  String subscriptionStatus = "trial";
  String subscriptionPlan = "free_trial";
  String effectivePlan = "growth";
  String planName = "Growth Studio";
  bool fullAccessOverride = false;
  bool isTrialPreview = false;
  bool isTrialActive = true;
  int trialDaysLeft = 7;
  String? trialEndsAt;
  Map<String, dynamic> entitlements = {};
  List<Map<String, dynamic>> subscriptionPlans = [];
  String conciergeWhatsapp = "";

  bool hasFeature(String featureKey) {
    if (fullAccessOverride) return true;
    if (entitlements.isEmpty) return true;
    if (entitlements['fullAccessOverride'] == true) return true;
    if (entitlements['gatingEnabled'] == false) return true;
    final features = entitlements['features'];
    if (features is! Map) return true;
    if (!features.containsKey(featureKey)) return true;
    return features[featureKey] == true;
  }

  Future<void> syncSubscriptionDetails() async {
    try {
      final plansRes = await api.fetchSubscriptionPlans();
      final rawPlans = plansRes['plans'];
      if (rawPlans is List) {
        subscriptionPlans = rawPlans
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    if (!isAuthenticated) return;
    try {
      final st = await api.fetchSubscriptionStatus();
      subscriptionStatus = (st['status'] ?? subscriptionStatus).toString();
      subscriptionPlan = (st['plan'] ?? subscriptionPlan).toString();
      effectivePlan = (st['effectivePlan'] ?? effectivePlan).toString();
      planName = (st['planName'] ?? planName).toString();
      fullAccessOverride = st['fullAccessOverride'] == true;
      isTrialPreview = st['isTrialPreview'] == true;
      isTrialActive = st['isTrialActive'] != false;
      trialDaysLeft = (st['trialDaysLeft'] is num)
          ? (st['trialDaysLeft'] as num).toInt()
          : trialDaysLeft;
      trialEndsAt = st['trialEndsAt']?.toString() ?? trialEndsAt;
      conciergeWhatsapp = (st['conciergeWhatsapp'] ?? conciergeWhatsapp).toString();
      conciergeUpiId = (st['conciergeUpiId'] ?? conciergeUpiId).toString();
      if (st['entitlements'] is Map) {
        entitlements = Map<String, dynamic>.from(st['entitlements'] as Map);
      }
      notifyListeners();
    } catch (_) {}
  }

  String get publicBookingUrl {
    final cleanSlug = salonSlug.trim();
    if (cleanSlug.isEmpty) return "${RuvexiApiConfig.webAppUrl}/book";
    return "${RuvexiApiConfig.webAppUrl}/book/$cleanSlug";
  }
  String conciergeUpiId = "";

  // Role state (RBAC enforced)
  String backendRole = "SALON_RECEPTIONIST";
  String userRole = "Receptionist"; // UI display mode: "Owner" | "Receptionist" | "Staff"
  String userBranchId = "";
  String userStaffId = "";
  String billingMode = "receptionist"; // "receptionist" | "staff_self_billing"
  String _effectiveUserBillingMode = "";

  bool get canSwitchRoles {
    final normalized = backendRole.toUpperCase();
    return normalized == "SALON_MANAGER" ||
        normalized == "OWNER" ||
        normalized == "MANAGER" ||
        normalized == "ADMIN" ||
        normalized == "MASTER_ADMIN";
  }

  bool get isSalonStaff {
    final normalized = backendRole.toUpperCase();
    return normalized == "SALON_STAFF" ||
        normalized == "STAFF" ||
        normalized == "STYLIST";
  }

  String get effectiveBillingMode {
    final brEff = activeBranch?.effectiveBillingMode.trim() ?? "";
    if (brEff.isNotEmpty) return brEff == "staff_self_billing" ? "staff_self_billing" : "receptionist";
    final brMode = activeBranch?.billingMode?.trim() ?? "";
    if (brMode.isNotEmpty) return brMode == "staff_self_billing" ? "staff_self_billing" : "receptionist";
    if (isSalonStaff && _effectiveUserBillingMode.isNotEmpty) {
      return _effectiveUserBillingMode == "staff_self_billing" ? "staff_self_billing" : "receptionist";
    }
    return billingMode == "staff_self_billing" ? "staff_self_billing" : "receptionist";
  }

  bool get isStaffSelfBillingMode => effectiveBillingMode == "staff_self_billing";

  /// Owners & Receptionists can always bill; SALON_STAFF can only bill in Staff Self-Billing mode.
  bool get canCurrentUserBill => canSwitchRoles || !isSalonStaff || isStaffSelfBillingMode;

  bool get isGeofenceActive => geofenceEnabled && salonLatitude != null && salonLongitude != null;

  bool get isStaffCheckedIn {
    if (myGeofenceStatus.containsKey('isClockedIn')) {
      return myGeofenceStatus['isClockedIn'] == true;
    }
    return linkedStaffProfile?.isClockedIn ?? false;
  }

  bool get isStaffGeofenceBlocked {
    if (!isSalonStaff) return false;
    final gf = myGeofenceStatus['geofence'];
    if (gf is Map && gf['active'] == true && myGeofenceStatus.containsKey('canBillNow')) {
      return myGeofenceStatus['canBillNow'] == false;
    }
    if (myGeofenceStatus['linkedStaff'] == false && isGeofenceActive) return true;
    final linked = linkedStaffProfile;
    if (linked != null && linked.geofenceActive) {
      return !linked.canBillNow;
    }
    if (isGeofenceActive) {
      if (linked == null) return true;
      return !linked.isClockedIn || linked.outOfBounds || !linked.isOnline || !linked.canBillNow;
    }
    return false;
  }

  String get staffGeofenceBlockReason {
    final fromStatus = (myGeofenceStatus['presenceReason'] ?? '').toString().trim();
    if (fromStatus.isNotEmpty) return fromStatus;
    final linkedReason = (linkedStaffProfile?.presenceReason ?? '').trim();
    if (linkedReason.isNotEmpty) return linkedReason;
    if (!isStaffCheckedIn) {
      return "Check in inside the ${geofenceRadiusMeters}m salon radius to start billing.";
    }
    if (linkedStaffProfile?.outOfBounds == true) {
      final leftAt = linkedStaffProfile!.leftGeofenceLabel;
      return leftAt.isNotEmpty
          ? "Outside salon radius since $leftAt. Return inside ${geofenceRadiusMeters}m to bill."
          : "Outside salon radius. Return inside ${geofenceRadiusMeters}m to bill.";
    }
    return "Verify GPS inside the ${geofenceRadiusMeters}m salon radius to bill.";
  }

  bool get canCurrentUserBillNow => canCurrentUserBill && !isStaffGeofenceBlocked;

  int get onlineStaffCount => branchStaff.where((s) => s.isOnline).length;

  /// Resolves the StaffMember profile linked to the signed-in user in the active branch.
  StaffMember? get linkedStaffProfile {
    if (userStaffId.isNotEmpty) {
      final byId = staff.where((s) => s.id == userStaffId);
      if (byId.isNotEmpty) return byId.first;
    }
    if (currentUserEmail.trim().isNotEmpty) {
      final em = currentUserEmail.trim().toLowerCase();
      final byEmail = staff.where((s) => s.email.trim().toLowerCase() == em);
      if (byEmail.isNotEmpty) return byEmail.first;
    }
    if (currentUserName.trim().isNotEmpty) {
      final nm = currentUserName.trim().toLowerCase();
      final byName = staff.where((s) => s.name.trim().toLowerCase() == nm);
      if (byName.isNotEmpty) return byName.first;
    }
    return staff.isNotEmpty && isSalonStaff ? staff.first : null;
  }

  /// Strictly checks whether the user has multi-branch authority to switch locations.
  /// Receptionists and Stylists are permanently locked to their single assigned branch.
  bool get canSwitchBranch => canSwitchRoles;

  double todayRevenue = 0.0;
  int todayAppointmentsCount = 0;
  int todayClientsCount = 0;
  double todayProfit = 0.0;

  bool isAuthenticated = false;
  bool isSyncing = false;
  String? lastSyncError;
  String currentUserName = "";
  String currentUserEmail = "";

  /// Dynamic time-based greeting (e.g. Good Morning, Good Afternoon, Good Evening)
  String getTimeBasedGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) {
      return "Good Morning,";
    } else if (hour >= 12 && hour < 17) {
      return "Good Afternoon,";
    } else {
      return "Good Evening,";
    }
  }

  String _formatName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return "";
    return trimmed.split(RegExp(r'\s+')).map((part) {
      if (part.isEmpty) return "";
      return part[0].toUpperCase() + (part.length > 1 ? part.substring(1).toLowerCase() : "");
    }).join(' ');
  }

  /// Real user display name formatted cleanly (title-cased)
  String get displayName {
    if (currentUserName.trim().isNotEmpty) {
      return _formatName(currentUserName);
    }
    if (currentUserEmail.trim().isNotEmpty) {
      final prefix = currentUserEmail.split('@').first.trim();
      if (prefix.isNotEmpty) {
        return _formatName(prefix.replaceAll(RegExp(r'[._0-9]'), ' ').trim());
      }
    }
    return userRole == "Owner"
        ? "Salon Owner"
        : (userRole == "Staff" ? "Stylist / Staff" : "Front Desk Receptionist");
  }

  /// Real user first name for friendly greetings
  String get displayFirstName {
    final name = displayName;
    if (name.isEmpty) return "Partner";
    return name.split(' ').first;
  }

  /// Single letter avatar initial
  String get userInitial {
    final name = displayName;
    if (name.isEmpty) return "R";
    return name[0].toUpperCase();
  }

  Customer? posSelectedCustomer;
  InSalonClient? activeBillingClient;
  String? activeBillingAppointmentId;
  int staffCompletedCount = 0;

  final List<SalonSeat> seats = [];
  final List<InSalonClient> inSalonClients = [];
  final List<ServiceItem> catalog = [];
  final List<PackageItem> packages = [];
  final List<Appointment> appointments = [];
  final List<Customer> customers = [];
  final List<StaffMember> staff = [];
  final Map<String, String> _staffIdAliases = {};

  String resolveStaffId(String id) => _staffIdAliases[id] ?? id;
  final List<InventoryItem> inventory = [];
  final List<ExpenseItem> expenses = [];
  final List<OfferItem> offers = [];
  final List<CartItem> posCart = [];
  final List<Map<String, dynamic>> invoices = [];
  final List<Map<String, dynamic>> membershipPlans = [];
  final List<Map<String, dynamic>> activeMemberships = [];
  Map<String, dynamic> loyaltyConfig = {
    'isEnabled': true,
    'cardTitle': 'Privilege Loyalty Card',
    'earnRatePercent': 5.0,
    'pointValueInr': 1.0,
    'minRedeemPoints': 100,
    'maxRedeemPercent': 50.0,
    'stampTarget': 10,
    'stampRewardTitle': 'Complimentary Signature Service',
    'welcomeBonusPoints': 50,
  };
  final List<SalonBranch> branches = [];
  SalonBranch? activeBranch;

  double discountAmount = 0.0;

  Map<String, dynamic>? activeMembershipForCustomer(String customerId) {
    for (final m in activeMemberships) {
      if ((m['customerId'] ?? '').toString() == customerId &&
          (m['status'] ?? 'active').toString().toLowerCase() == 'active') {
        return m;
      }
    }
    return null;
  }

  double membershipDiscountPercentFor(Customer? customer) {
    if (customer == null) return 0.0;
    final active = activeMembershipForCustomer(customer.id);
    if (active != null && active['discountPercent'] is num) {
      return (active['discountPercent'] as num).toDouble();
    }
    return customer.membershipDiscountPercent;
  }

  bool canEditInvoiceRecord(Map<String, dynamic> inv) {
    final st = (inv['status'] ?? '').toString().toLowerCase();
    if (st == 'refunded' || st == 'partially_refunded' || st == 'cancelled') return false;
    if (st == 'paid') return canSwitchRoles;
    return canCurrentUserBill;
  }

  RuvexiAppState({RuvexiApiClient? apiClient}) : api = apiClient ?? RuvexiApiClient() {
    api.onUnauthorized = () {
      _clearWorkspaceData();
      isAuthenticated = false;
      notifyListeners();
    };
  }

  String _baseSalonLocation = "";
  String _baseSalonPhone = "";
  int _baseSalonChairs = 6;
  double? _baseSalonLatitude;
  double? _baseSalonLongitude;
  int _baseGeofenceRadiusMeters = 100;
  bool _baseGeofenceEnabled = true;

  void _syncActiveBranchSnapshot() {
    final b = activeBranch;
    if (b == null) {
      salonLocation = _baseSalonLocation;
      salonPhone = _baseSalonPhone;
      salonChairs = _baseSalonChairs;
      salonLatitude = _baseSalonLatitude;
      salonLongitude = _baseSalonLongitude;
      geofenceRadiusMeters = _baseGeofenceRadiusMeters;
      geofenceEnabled = _baseGeofenceEnabled;
      return;
    }
    salonChairs = b.chairs > 0 ? b.chairs : _baseSalonChairs;
    final locParts = [b.address, b.city].where((s) => s.trim().isNotEmpty).toList();
    salonLocation = locParts.isNotEmpty ? locParts.join(", ") : _baseSalonLocation;
    salonPhone = b.phone.trim().isNotEmpty ? b.phone.trim() : _baseSalonPhone;
    salonLatitude = b.latitude ?? _baseSalonLatitude;
    salonLongitude = b.longitude ?? _baseSalonLongitude;
    geofenceRadiusMeters = b.geofenceRadiusMeters ?? _baseGeofenceRadiusMeters;
    geofenceEnabled = b.geofenceEnabled ?? _baseGeofenceEnabled;
  }

  void stopPresenceTimers() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _presencePollTimer?.cancel();
    _presencePollTimer = null;
    _sessionRetryTimer?.cancel();
    _sessionRetryTimer = null;
  }

  void _configurePresenceTimers() {
    stopPresenceTimers();
    if (!isAuthenticated) return;
    if (isSalonStaff && isStaffCheckedIn) {
      _heartbeatTimer = Timer.periodic(const Duration(seconds: 45), (_) {
        if (!isAuthenticated || !isSalonStaff || !isStaffCheckedIn) {
          _heartbeatTimer?.cancel();
          _heartbeatTimer = null;
          return;
        }
        pingCurrentStaffLocation(silent: true);
      });
    } else if (canSwitchRoles) {
      _presencePollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!isAuthenticated || !canSwitchRoles) {
          _presencePollTimer?.cancel();
          _presencePollTimer = null;
          return;
        }
        refreshStaffPresence();
      });
    }
  }

  @override
  void dispose() {
    stopPresenceTimers();
    super.dispose();
  }

  void _rebuildSeats(int chairCount) {
    final count = chairCount.clamp(1, 24);
    seats.clear();
    final scopedInSalon = branchInSalonClients;
    for (int i = 1; i <= count; i++) {
      final seatId = "S-$i";
      final occupying = scopedInSalon.where((c) => c.seatId == seatId && c.status == "In Salon").toList();
      seats.add(SalonSeat(
        id: seatId,
        isInUse: occupying.isNotEmpty,
        currentClientId: occupying.isNotEmpty ? occupying.first.id : null,
        currentClientName: occupying.isNotEmpty ? occupying.first.customerName : null,
      ));
    }
  }

  void _clearWorkspaceData() {
    stopPresenceTimers();
    salonId = "";
    salonSlug = "";
    salonName = "";
    salonLocation = "";
    salonPhone = "";
    salonGstin = "";
    salonUpiId = "";
    salonChairs = 6;
    subscriptionStatus = "trial";
    subscriptionPlan = "free_trial";
    effectivePlan = "growth";
    planName = "Growth Studio";
    fullAccessOverride = false;
    isTrialPreview = false;
    isTrialActive = true;
    trialDaysLeft = 7;
    trialEndsAt = null;
    entitlements = {};
    conciergeWhatsapp = "";
    conciergeUpiId = "";
    backendRole = "SALON_RECEPTIONIST";
    userRole = "Receptionist";
    userBranchId = "";
    userStaffId = "";
    billingMode = "receptionist";
    _effectiveUserBillingMode = "";
    currentUserName = "";
    currentUserEmail = "";
    todayRevenue = 0.0;
    todayAppointmentsCount = 0;
    todayClientsCount = 0;
    todayProfit = 0.0;
    staffCompletedCount = 0;
    posSelectedCustomer = null;
    activeBillingClient = null;
    catalog.clear();
    customers.clear();
    staff.clear();
    inventory.clear();
    appointments.clear();
    expenses.clear();
    invoices.clear();
    inSalonClients.clear();
    seats.clear();
    posCart.clear();
    offers.clear();
    packages.clear();
    membershipPlans.clear();
    activeMemberships.clear();
    loyaltyConfig = {};
    activeBillingAppointmentId = null;
    lastSyncError = null;
    discountAmount = 0.0;
    tipAmount = 0.0;
    branches.clear();
    _staffIdAliases.clear();
    activeBranch = null;
    _baseSalonLocation = "";
    _baseSalonPhone = "";
    _baseSalonChairs = 6;
    salonLatitude = null;
    salonLongitude = null;
    geofenceRadiusMeters = 100;
    geofenceEnabled = true;
    _baseSalonLatitude = null;
    _baseSalonLongitude = null;
    _baseGeofenceRadiusMeters = 100;
    _baseGeofenceEnabled = true;
    myGeofenceStatus = {};
    staffPresenceEvents = [];
    lastLocationFix = null;
    lastGeofenceError = null;
    isGeofenceBusy = false;
    _lastTokenRefreshAt = null;
  }

  void _applyUserAndSalon(Map<String, dynamic>? userMap, Map<String, dynamic>? salonMap) {
    if (userMap != null) {
      currentUserName = (userMap['name'] ?? '').toString();
      currentUserEmail = (userMap['email'] ?? '').toString();
      backendRole = (userMap['role'] ?? 'SALON_RECEPTIONIST').toString().toUpperCase();
      userBranchId = (userMap['branchId'] ?? userMap['branch_id'] ?? '').toString();
      userStaffId = (userMap['staffId'] ?? userMap['staff_id'] ?? '').toString();
      _effectiveUserBillingMode = (userMap['effectiveBillingMode'] ?? '').toString();
      userRole = canSwitchRoles ? 'Owner' : (isSalonStaff ? 'Staff' : 'Receptionist');
      if (currentUserName.isNotEmpty) {
        api.setUserName(currentUserName);
      }
      if (currentUserEmail.isNotEmpty) {
        api.setUserEmail(currentUserEmail);
      }
    }
    if (salonMap != null) {
      salonId = (salonMap['id'] ?? '').toString();
      salonSlug = (salonMap['slug'] ?? '').toString();
      salonName = (salonMap['name'] ?? '').toString();
      final rawMode = (salonMap['billingMode'] ?? salonMap['effectiveBillingMode'] ?? '').toString();
      if (rawMode.isNotEmpty) {
        billingMode = rawMode == 'staff_self_billing' ? 'staff_self_billing' : 'receptionist';
      }
      final city = (salonMap['city'] ?? '').toString();
      final branch = (salonMap['branch'] ?? '').toString();
      salonLocation = city.isNotEmpty ? city : (branch.isNotEmpty ? branch : (salonMap['address'] ?? '').toString());
      salonPhone = (salonMap['phone'] ?? '').toString();
      salonGstin = (salonMap['gstin'] ?? '').toString();
      salonUpiId = (salonMap['upiId'] ?? '').toString();
      salonChairs = (salonMap['chairs'] is num) ? (salonMap['chairs'] as num).toInt() : 6;
      _baseSalonLocation = salonLocation;
      _baseSalonPhone = salonPhone;
      _baseSalonChairs = salonChairs;
      final rawLat = salonMap['latitude'];
      final rawLng = salonMap['longitude'];
      final rawRadius = salonMap['geofenceRadiusMeters'];
      _baseSalonLatitude = (rawLat is num) ? rawLat.toDouble() : double.tryParse('${rawLat ?? ''}');
      _baseSalonLongitude = (rawLng is num) ? rawLng.toDouble() : double.tryParse('${rawLng ?? ''}');
      _baseGeofenceRadiusMeters = (rawRadius is num)
          ? rawRadius.toInt()
          : (int.tryParse('${rawRadius ?? 100}') ?? 100);
      _baseGeofenceEnabled = salonMap['geofenceEnabled'] != false;
      salonLatitude = _baseSalonLatitude;
      salonLongitude = _baseSalonLongitude;
      geofenceRadiusMeters = _baseGeofenceRadiusMeters;
      geofenceEnabled = _baseGeofenceEnabled;
      subscriptionStatus = (salonMap['subscriptionStatus'] ?? 'trial').toString();
      subscriptionPlan = (salonMap['subscriptionPlan'] ?? 'free_trial').toString();
      fullAccessOverride = salonMap['fullAccessOverride'] == true;
      isTrialActive = salonMap['isTrialActive'] != false;
      trialDaysLeft = (salonMap['trialDaysLeft'] is num) ? (salonMap['trialDaysLeft'] as num).toInt() : 7;
      trialEndsAt = salonMap['trialEndsAt']?.toString();
      if (salonMap['entitlements'] is Map) {
        entitlements = Map<String, dynamic>.from(salonMap['entitlements'] as Map);
        effectivePlan = (entitlements['plan'] ?? effectivePlan).toString();
        planName = (entitlements['planName'] ?? planName).toString();
        if (entitlements['fullAccessOverride'] == true) {
          fullAccessOverride = true;
        }
        isTrialPreview = entitlements['isTrialPreview'] == true;
      }
    }
    if (userMap != null || salonMap != null) {
      unawaited(api.setCachedSessionProfile({
        'name': currentUserName,
        'email': currentUserEmail,
        'role': backendRole,
        'branchId': userBranchId,
        'staffId': userStaffId,
        'effectiveBillingMode': _effectiveUserBillingMode,
        'salonId': salonId,
        'salonSlug': salonSlug,
        'salonName': salonName,
        'billingMode': billingMode,
      }));
    }
  }

  void _hydrateCachedProfile(String? cachedName, String? cachedEmail, Map<String, dynamic>? cachedProfile) {
    if (cachedProfile != null && cachedProfile.isNotEmpty) {
      final cachedRole = (cachedProfile['role'] ?? '').toString().trim().toUpperCase();
      if (cachedRole.isNotEmpty) {
        backendRole = cachedRole;
        userRole = canSwitchRoles ? 'Owner' : (isSalonStaff ? 'Staff' : 'Receptionist');
      }
      final nameVal = (cachedProfile['name'] ?? '').toString().trim();
      final emailVal = (cachedProfile['email'] ?? '').toString().trim();
      if (nameVal.isNotEmpty) currentUserName = nameVal;
      if (emailVal.isNotEmpty) currentUserEmail = emailVal;
      final branchVal = (cachedProfile['branchId'] ?? '').toString();
      final staffVal = (cachedProfile['staffId'] ?? '').toString();
      final effBill = (cachedProfile['effectiveBillingMode'] ?? '').toString();
      final sId = (cachedProfile['salonId'] ?? '').toString();
      final sSlug = (cachedProfile['salonSlug'] ?? '').toString();
      final sName = (cachedProfile['salonName'] ?? '').toString();
      final bMode = (cachedProfile['billingMode'] ?? '').toString();
      if (branchVal.isNotEmpty) userBranchId = branchVal;
      if (staffVal.isNotEmpty) userStaffId = staffVal;
      if (effBill.isNotEmpty) _effectiveUserBillingMode = effBill;
      if (sId.isNotEmpty) salonId = sId;
      if (sSlug.isNotEmpty) salonSlug = sSlug;
      if (sName.isNotEmpty) salonName = sName;
      if (bMode.isNotEmpty) {
        billingMode = bMode == 'staff_self_billing' ? 'staff_self_billing' : 'receptionist';
      }
    }
    if (cachedName != null && cachedName.isNotEmpty) {
      currentUserName = cachedName;
    }
    if (cachedEmail != null && cachedEmail.isNotEmpty) {
      currentUserEmail = cachedEmail;
    }
  }

  void _scheduleSessionRetry() {
    _sessionRetryTimer?.cancel();
    _sessionRetryTimer = Timer(const Duration(seconds: 20), () {
      if (!isAuthenticated || isSyncing) return;
      unawaited(syncWorkspace().catchError((_) {}));
    });
  }

  /// Silently extends the sliding JWT session when online so active users stay signed in.
  Future<void> refreshSessionIfNeeded({bool force = false}) async {
    if (!isAuthenticated) return;
    final token = await api.getToken();
    if (token == null || token.isEmpty) return;
    final last = _lastTokenRefreshAt;
    if (!force && last != null && DateTime.now().difference(last) < const Duration(hours: 6)) {
      return;
    }
    try {
      final res = await api.refreshSession();
      _lastTokenRefreshAt = DateTime.now();
      _applyUserAndSalon(
        res['user'] is Map ? Map<String, dynamic>.from(res['user']) : null,
        res['salon'] is Map ? Map<String, dynamic>.from(res['salon']) : null,
      );
      notifyListeners();
    } on RuvexiApiException catch (e) {
      if (e.statusCode != 401) {
        debugPrint("Session refresh deferred: ${e.message}");
      }
    } catch (e) {
      debugPrint("Session refresh deferred: $e");
    }
  }

  Future<bool> restoreSession() async {
    final token = await api.getToken();
    if (token == null || token.isEmpty) {
      isAuthenticated = false;
      notifyListeners();
      return false;
    }

    // Pre-hydrate cached user/role/salon immediately for zero-flicker & offline startup
    final cachedName = await api.getUserName();
    final cachedEmail = await api.getUserEmail();
    final cachedProfile = await api.getCachedSessionProfile();
    _hydrateCachedProfile(cachedName, cachedEmail, cachedProfile);

    try {
      await syncWorkspace().timeout(const Duration(seconds: 20));
      isAuthenticated = true;
      _sessionRetryTimer?.cancel();
      _sessionRetryTimer = null;
      notifyListeners();
      unawaited(refreshSessionIfNeeded());
      return true;
    } on RuvexiApiException catch (e) {
      if (e.statusCode == 401) {
        await api.clearToken();
        _clearWorkspaceData();
        isAuthenticated = false;
        notifyListeners();
        return false;
      }
      // Transient server error (5xx/429/etc.) — keep session alive and retry in background.
      isAuthenticated = true;
      lastSyncError = e.message;
      _scheduleSessionRetry();
      notifyListeners();
      return true;
    } catch (e) {
      // Offline / DNS / timeout — never wipe stored JWT on transient connectivity failures.
      isAuthenticated = true;
      lastSyncError = e.toString();
      _scheduleSessionRetry();
      notifyListeners();
      return true;
    }
  }

  Future<bool> login({required String identifier, required String password}) async {
    lastSyncError = null;
    final res = await api.login(identifier: identifier, password: password);
    _clearWorkspaceData();
    _applyUserAndSalon(
      res['user'] is Map ? Map<String, dynamic>.from(res['user']) : null,
      res['salon'] is Map ? Map<String, dynamic>.from(res['salon']) : null,
    );
    isAuthenticated = true;
    await syncWorkspace();
    notifyListeners();
    return true;
  }

  Future<bool> signup({
    required String ownerName,
    required String salonNameInput,
    required String email,
    required String password,
    String phone = '',
    String city = '',
  }) async {
    lastSyncError = null;
    final res = await api.signup(
      ownerName: ownerName,
      salonName: salonNameInput,
      email: email,
      password: password,
      phone: phone,
      city: city,
    );
    _clearWorkspaceData();
    _applyUserAndSalon(
      res['user'] is Map ? Map<String, dynamic>.from(res['user']) : null,
      res['salon'] is Map ? Map<String, dynamic>.from(res['salon']) : null,
    );
    isAuthenticated = true;
    await syncWorkspace();
    notifyListeners();
    return true;
  }

  Future<bool> loginWithGoogle() async {
    lastSyncError = null;
    String clientId = RuvexiApiConfig.googleClientId;
    if (clientId.isEmpty) {
      try {
        final cfg = await api.fetchPublicConfig();
        clientId = (cfg['googleClientId'] ?? '').toString();
      } catch (_) {}
    }

    final googleSignIn = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: clientId.isNotEmpty ? clientId : null,
    );

    try {
      await googleSignIn.signOut();
    } catch (_) {}

    final account = await googleSignIn.signIn();
    if (account == null) {
      throw RuvexiApiException('Google sign-in was cancelled.');
    }

    final auth = await account.authentication;
    if ((auth.idToken == null || auth.idToken!.isEmpty) &&
        (auth.accessToken == null || auth.accessToken!.isEmpty)) {
      throw RuvexiApiException('Could not obtain Google credentials. Please sign in with email & password.');
    }

    final res = await api.googleAuth(idToken: auth.idToken, accessToken: auth.accessToken);
    _clearWorkspaceData();
    _applyUserAndSalon(
      res['user'] is Map ? Map<String, dynamic>.from(res['user']) : null,
      res['salon'] is Map ? Map<String, dynamic>.from(res['salon']) : null,
    );
    isAuthenticated = true;
    await syncWorkspace();
    notifyListeners();
    return true;
  }

  Future<void> requestPasswordReset(String email) async {
    await api.requestPasswordReset(email);
  }

  Future<void> requestOtp(String emailOrPhone) async {
    await api.requestOtp(emailOrPhone);
  }

  Future<bool> verifyOtp({
    String emailOrPhone = '',
    String? phone,
    required String otp,
  }) async {
    lastSyncError = null;
    final res = await api.verifyOtp(emailOrPhone: emailOrPhone, phone: phone, otp: otp);
    _clearWorkspaceData();
    _applyUserAndSalon(
      res['user'] is Map ? Map<String, dynamic>.from(res['user']) : null,
      res['salon'] is Map ? Map<String, dynamic>.from(res['salon']) : null,
    );
    isAuthenticated = true;
    await syncWorkspace();
    notifyListeners();
    return true;
  }

  Future<void> syncWorkspace() async {
    isSyncing = true;
    lastSyncError = null;
    notifyListeners();

    try {
      // Run bootstrap + branches in parallel; fetch expenses only once role is confirmed as manager
      final branchesFuture = api.fetchBranches().catchError((_) => <dynamic>[]);
      final data = await api.fetchBootstrap();
      _applyUserAndSalon(
        data['user'] is Map ? Map<String, dynamic>.from(data['user']) : null,
        data['salon'] is Map ? Map<String, dynamic>.from(data['salon']) : null,
      );
      final expensesFuture = canSwitchRoles
          ? api.fetchExpenses().catchError((_) => <dynamic>[])
          : Future<List<dynamic>>.value(<dynamic>[]);

      final rawServices = (data['services'] as List?) ?? [];
      final parsedServices = rawServices.whereType<Map>().map((m) => ServiceItem.fromJson(Map<String, dynamic>.from(m))).toList();

      catalog
        ..clear()
        ..addAll(parsedServices);

      final rawCustomers = (data['customers'] as List?) ?? [];
      customers
        ..clear()
        ..addAll(rawCustomers.whereType<Map>().map((m) => Customer.fromJson(Map<String, dynamic>.from(m))));

      final rawStaff = (data['staff'] as List?) ?? [];
      staff
        ..clear()
        ..addAll(rawStaff.whereType<Map>().map((m) => StaffMember.fromJson(Map<String, dynamic>.from(m))));

      final rawInventory = (data['inventory'] as List?) ?? [];
      inventory
        ..clear()
        ..addAll(rawInventory.whereType<Map>().map((m) => InventoryItem.fromJson(Map<String, dynamic>.from(m))));

      final rawAppointments = (data['appointments'] as List?) ?? [];
      appointments
        ..clear()
        ..addAll(rawAppointments.whereType<Map>().map((m) => Appointment.fromJson(Map<String, dynamic>.from(m))));

      final rawInvoices = (data['invoices'] as List?) ?? [];
      invoices
        ..clear()
        ..addAll(rawInvoices.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));

      final rawPlans = (data['membershipPlans'] as List?) ?? [];
      membershipPlans
        ..clear()
        ..addAll(rawPlans.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));

      final rawActiveMemberships = (data['activeMemberships'] as List?) ?? [];
      activeMemberships
        ..clear()
        ..addAll(rawActiveMemberships.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));

      if (data['loyaltyConfig'] is Map) {
        loyaltyConfig = Map<String, dynamic>.from(data['loyaltyConfig'] as Map);
      }

      final parallelResults = await Future.wait<List<dynamic>>([expensesFuture, branchesFuture]);
      final rawExpenses = parallelResults[0];
      expenses
        ..clear()
        ..addAll(rawExpenses.whereType<Map>().map((m) => ExpenseItem.fromJson(Map<String, dynamic>.from(m))));

      final rawBranches = parallelResults[1];
      branches
        ..clear()
        ..addAll(rawBranches.whereType<Map>().map((m) => SalonBranch.fromJson(Map<String, dynamic>.from(m))));
      if (branches.isEmpty) {
        activeBranch = null;
      } else if (!canSwitchBranch && userBranchId.isNotEmpty) {
        final assigned = branches.where(
          (b) => b.id == userBranchId || b.name.toLowerCase() == userBranchId.toLowerCase(),
        ).toList();
        if (assigned.isNotEmpty) {
          activeBranch = assigned.first;
        } else if (branches.isNotEmpty) {
          activeBranch = branches.first;
        }
      } else if (branches.length == 1) {
        activeBranch = branches.first;
      } else if (activeBranch != null && !branches.any((b) => b.id == activeBranch!.id)) {
        activeBranch = null;
      }
      _syncActiveBranchSnapshot();
      _applyBranchPricingToCatalog();

      // Preserve existing active walk-ins while syncing branch-scoped appointment-based clients
      final existingWalkIns = inSalonClients.where((c) => c.status != 'Completed' && c.id.startsWith('ins_')).toList();
      final List<InSalonClient> updatedClients = [...existingWalkIns];
      int chairIdx = branchInSalonClients.where((c) => c.status != 'Completed' && c.id.startsWith('ins_')).length + 1;
      for (final apt in branchAppointments) {
        if (apt.status == 'In Service' && !updatedClients.any((c) => c.id == apt.id)) {
          final seatId = chairIdx <= salonChairs ? 'S-${chairIdx++}' : 'Waiting';
          final matchedServices = catalog
              .where((s) => s.name.trim().toLowerCase() == apt.serviceName.trim().toLowerCase())
              .toList();
          updatedClients.add(InSalonClient(
            id: apt.id,
            customerName: apt.customerName,
            phone: apt.customerPhone,
            services: matchedServices.isNotEmpty
                ? matchedServices
                : [ServiceItem(id: apt.id, name: apt.serviceName, category: 'Hair', price: apt.price, durationMinutes: apt.durationMinutes)],
            assignedStaff: apt.staffName,
            seatId: seatId,
            checkInTime: DateFormat('hh:mm a').format(apt.time),
            elapsedMinutes: DateTime.now().difference(apt.time).inMinutes.clamp(1, 180),
            status: seatId == 'Waiting' ? 'Waiting' : 'In Salon',
            notes: apt.notes,
            branchId: apt.branchId.isNotEmpty ? apt.branchId : (activeBranch?.id ?? ''),
          ));
        }
      }
      inSalonClients
        ..clear()
        ..addAll(updatedClients);
      _rebuildSeats(salonChairs);

      // Compute dashboard KPIs scoped to the active branch
      recalculateBranchMetrics();

      if (canSwitchRoles) {
        api.fetchReportsSummary(branchId: activeBranch?.id).then((report) {
          if (report['netProfit'] is num) {
            todayProfit = (report['netProfit'] as num).toDouble();
            notifyListeners();
          }
        }).catchError((_) {});
        unawaited(refreshStaffPresence());
      } else if (isSalonStaff) {
        unawaited(refreshMyGeofenceStatus());
      }
      _configurePresenceTimers();
      _sessionRetryTimer?.cancel();
      _sessionRetryTimer = null;
      unawaited(refreshSessionIfNeeded());
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  void switchRole(String role) {
    if (!canSwitchRoles) return;
    if (role == "Owner" || role == "Receptionist") {
      userRole = role;
      notifyListeners();
      if (role == "Owner" && !isSyncing) {
        syncWorkspace();
      }
    }
  }

  Future<void> updateSalonProfile({String? name, String? location, String? gstin, String? phone, String? address}) async {
    final trimmedName = name?.trim();
    final trimmedLoc = location?.trim();
    final trimmedGstin = gstin?.trim();
    final trimmedPhone = phone?.trim();
    final trimmedAddress = address?.trim();
    final updated = await api.updateSalonSettings({
      if (trimmedName != null && trimmedName.isNotEmpty) 'name': trimmedName,
      if (trimmedLoc != null && trimmedLoc.isNotEmpty) 'city': trimmedLoc,
      if (trimmedGstin != null && trimmedGstin.isNotEmpty) 'gstin': trimmedGstin,
      if (trimmedPhone != null && trimmedPhone.isNotEmpty) 'phone': trimmedPhone,
      if (trimmedAddress != null && trimmedAddress.isNotEmpty) 'address': trimmedAddress,
    });
    _applyUserAndSalon(null, updated);
    await fetchBranches();
    notifyListeners();
  }

  Future<void> updateSalonGeofence({
    double? latitude,
    double? longitude,
    int? radiusMeters,
    bool? enabled,
    bool clearLocation = false,
  }) async {
    final payload = <String, dynamic>{
      if (clearLocation) 'latitude': null else if (latitude != null) 'latitude': latitude,
      if (clearLocation) 'longitude': null else if (longitude != null) 'longitude': longitude,
      if (radiusMeters != null) 'geofenceRadiusMeters': radiusMeters,
      if (enabled != null) 'geofenceEnabled': enabled,
    };
    final updated = await api.updateSalonSettings(payload);
    _applyUserAndSalon(null, updated);
    await fetchBranches();
    _syncActiveBranchSnapshot();
    notifyListeners();
  }

  Future<void> refreshMyGeofenceStatus() async {
    if (!isSalonStaff) return;
    try {
      final res = await api.fetchMyGeofenceStatus();
      myGeofenceStatus = res;
      lastGeofenceError = null;
      _configurePresenceTimers();
      notifyListeners();
    } catch (e) {
      debugPrint("refreshMyGeofenceStatus error: $e");
    }
  }

  Future<void> refreshStaffPresence() async {
    if (!canSwitchRoles) return;
    try {
      final res = await api.fetchStaffPresence(branchId: activeBranch?.id);
      final liveList = res['staff'];
      if (liveList is List) {
        final byId = <String, StaffMember>{};
        for (final row in liveList.whereType<Map>()) {
          final parsed = StaffMember.fromJson(Map<String, dynamic>.from(row));
          if (parsed.id.isNotEmpty) byId[parsed.id] = parsed;
        }
        for (int i = 0; i < staff.length; i++) {
          final updated = byId[staff[i].id];
          if (updated != null) staff[i] = updated;
        }
      }
      final events = res['events'];
      if (events is List) {
        staffPresenceEvents = events
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      notifyListeners();
    } catch (e) {
      debugPrint("refreshStaffPresence error: $e");
    }
  }

  void _applyStaffPresencePayload(Map<String, dynamic> res) {
    myGeofenceStatus = {
      ...myGeofenceStatus,
      ...res,
      'linkedStaff': true,
    };
    final rawStaff = res['staff'];
    if (rawStaff is Map) {
      final updated = StaffMember.fromJson(Map<String, dynamic>.from(rawStaff));
      final idx = staff.indexWhere((s) => s.id == updated.id);
      if (idx >= 0) {
        staff[idx] = updated;
      } else {
        staff.add(updated);
      }
      myGeofenceStatus['isClockedIn'] = updated.isClockedIn;
      myGeofenceStatus['clockedInAt'] = updated.checkInTime;
      myGeofenceStatus['clockedOutAt'] = updated.clockedOutAt;
    }
  }

  Future<Map<String, dynamic>> checkInCurrentStaff({LocationFix? fix}) async {
    isGeofenceBusy = true;
    lastGeofenceError = null;
    notifyListeners();
    try {
      final effectiveFix = fix ?? (isGeofenceActive ? await LocationService.getCurrentLocation() : null);
      if (effectiveFix != null) lastLocationFix = effectiveFix;
      final res = await api.staffCheckIn(
        latitude: effectiveFix?.latitude,
        longitude: effectiveFix?.longitude,
        accuracyMeters: effectiveFix?.accuracyMeters,
      );
      _applyStaffPresencePayload(res);
      _configurePresenceTimers();
      return res;
    } catch (e) {
      lastGeofenceError = e.toString();
      rethrow;
    } finally {
      isGeofenceBusy = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> pingCurrentStaffLocation({
    LocationFix? fix,
    bool silent = true,
  }) async {
    try {
      final effectiveFix = fix ?? await LocationService.getCurrentLocation();
      lastLocationFix = effectiveFix;
      final res = await api.staffLocationPing(
        latitude: effectiveFix.latitude,
        longitude: effectiveFix.longitude,
        accuracyMeters: effectiveFix.accuracyMeters,
      );
      _applyStaffPresencePayload(res);
      lastGeofenceError = null;
      notifyListeners();
      return res;
    } catch (e) {
      if (!silent) {
        lastGeofenceError = e.toString();
        notifyListeners();
        rethrow;
      }
      debugPrint("Silent location ping failed: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>> checkOutCurrentStaff({LocationFix? fix}) async {
    isGeofenceBusy = true;
    lastGeofenceError = null;
    notifyListeners();
    try {
      LocationFix? effectiveFix = fix;
      if (effectiveFix == null) {
        try {
          effectiveFix = await LocationService.getCurrentLocation();
        } catch (_) {
          effectiveFix = lastLocationFix;
        }
      }
      if (effectiveFix != null) lastLocationFix = effectiveFix;
      final res = await api.staffCheckOut(
        latitude: effectiveFix?.latitude,
        longitude: effectiveFix?.longitude,
        accuracyMeters: effectiveFix?.accuracyMeters,
      );
      _applyStaffPresencePayload(res);
      _configurePresenceTimers();
      return res;
    } catch (e) {
      lastGeofenceError = e.toString();
      rethrow;
    } finally {
      isGeofenceBusy = false;
      notifyListeners();
    }
  }

  Future<void> updateSalonDetails({
    required String name,
    String? branch,
    String? city,
    String? address,
    String? phone,
    int? chairs,
  }) async {
    final updated = await api.updateSalonSettings({
      'name': name.trim(),
      if (branch != null && branch.trim().isNotEmpty) 'branch': branch.trim(),
      if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
      if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (chairs != null) 'chairs': chairs,
    });
    _applyUserAndSalon(null, updated);
    await fetchBranches();
    notifyListeners();
  }

  Future<void> updateSalonPaymentSettings({required String upiId, String? payeeName}) async {
    final trimmedUpi = upiId.trim();
    salonUpiId = trimmedUpi;
    notifyListeners();
    try {
      final updated = await api.updateSalonSettings({
        'upiId': trimmedUpi,
        if (payeeName != null && payeeName.trim().isNotEmpty) 'upiPayeeName': payeeName.trim(),
      });
      _applyUserAndSalon(null, updated);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updateSalonBillingMode(String mode) async {
    final norm = mode == 'staff_self_billing' ? 'staff_self_billing' : 'receptionist';
    billingMode = norm;
    notifyListeners();
    final updated = await api.updateSalonSettings({'billingMode': norm});
    _applyUserAndSalon(null, updated);
    await fetchBranches();
    notifyListeners();
  }

  Future<void> fetchBranches() async {
    try {
      final rawBranches = await api.fetchBranches();
      branches
        ..clear()
        ..addAll(rawBranches.whereType<Map>().map((m) => SalonBranch.fromJson(Map<String, dynamic>.from(m))));
      if (!canSwitchBranch && userBranchId.isNotEmpty) {
        final assigned = branches.where((b) => b.id == userBranchId || b.name.toLowerCase() == userBranchId.toLowerCase()).toList();
        if (assigned.isNotEmpty) {
          activeBranch = assigned.first;
        } else if (branches.isNotEmpty) {
          activeBranch = branches.first;
        }
      } else if (branches.length == 1) {
        activeBranch = branches.first;
      } else if (activeBranch != null && !branches.any((b) => b.id == activeBranch!.id)) {
        activeBranch = null;
      }
      _syncActiveBranchSnapshot();
      _rebuildSeats(salonChairs);
      _applyBranchPricingToCatalog();
      recalculateBranchMetrics();
      notifyListeners();
    } catch (e) {
      debugPrint("Error fetching branches: $e");
    }
  }

  Future<SalonBranch?> createBranch({
    required String name,
    required String city,
    String? address,
    String? phone,
    String? email,
    int chairs = 6,
    String? upiId,
    String? upiPayeeName,
    String? billingMode,
    double? latitude,
    double? longitude,
    int? geofenceRadiusMeters,
    bool? geofenceEnabled,
  }) async {
    if (!canSwitchBranch) {
      debugPrint("Branch creation blocked: Receptionists cannot add branches.");
      return null;
    }
    final res = await api.createBranch({
      'name': name.trim(),
      'city': city.trim(),
      if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (upiId != null && upiId.trim().isNotEmpty) 'upiId': upiId.trim(),
      if (upiPayeeName != null && upiPayeeName.trim().isNotEmpty) 'upiPayeeName': upiPayeeName.trim(),
      if (billingMode != null && billingMode.trim().isNotEmpty) 'billingMode': billingMode.trim(),
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (geofenceRadiusMeters != null) 'geofenceRadiusMeters': geofenceRadiusMeters,
      if (geofenceEnabled != null) 'geofenceEnabled': geofenceEnabled,
      'chairs': chairs,
      'isActive': true,
    });
    final newBranch = SalonBranch.fromJson(res);
    branches.add(newBranch);
    activeBranch ??= newBranch;
    notifyListeners();
    return newBranch;
  }

  Future<void> updateBranch(String branchId, Map<String, dynamic> data) async {
    if (!canSwitchBranch) {
      debugPrint("Branch update blocked: Receptionists cannot modify branches.");
      return;
    }
    final res = await api.updateBranch(branchId, data);
    final updated = SalonBranch.fromJson(res);
    final idx = branches.indexWhere((b) => b.id == branchId);
    if (idx != -1) {
      branches[idx] = updated;
    }
    if (activeBranch?.id == branchId) {
      activeBranch = updated;
      _syncActiveBranchSnapshot();
      _rebuildSeats(salonChairs);
      _applyBranchPricingToCatalog();
      recalculateBranchMetrics();
    }
    notifyListeners();
  }

  Future<void> deleteBranch(String branchId) async {
    if (!canSwitchBranch) {
      debugPrint("Branch delete blocked: Receptionists cannot delete branches.");
      return;
    }
    await api.deleteBranch(branchId);
    branches.removeWhere((b) => b.id == branchId);
    if (activeBranch?.id == branchId) {
      activeBranch = branches.isNotEmpty ? branches.first : null;
      _syncActiveBranchSnapshot();
      _rebuildSeats(salonChairs);
      _applyBranchPricingToCatalog();
      recalculateBranchMetrics();
    }
    notifyListeners();
  }

  static const Set<String> _placeholderCustomerNames = {
    '',
    'walk-in guest',
    'walk-in customer',
    'walkin',
    'guest',
    'anonymous',
    'walk-in',
    'valued guest',
    'valued client',
    'new client',
    'salon guest',
    'block',
    'blocked',
    'break',
    'time block',
  };

  static String normalizePhoneDigits(String? raw) {
    return (raw ?? '').replaceAll(RegExp(r'\D'), '');
  }

  static String phoneMatchKey(String? raw) => _normalizeContactPhone(raw);

  static bool isPlaceholderCustomerName(String? raw) {
    final norm = (raw ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return _placeholderCustomerNames.contains(norm);
  }

  Customer? findCustomerByPhone(String? phone, {Iterable<Customer>? pool}) {
    final key = phoneMatchKey(phone);
    if (key.isEmpty) return null;
    for (final c in (pool ?? customers)) {
      if (phoneMatchKey(c.phone) == key) return c;
    }
    return null;
  }

  Customer _upsertLocalCustomer(
    Customer candidate, {
    String? replaceId,
    bool preferCandidateValues = false,
  }) {
    final key = phoneMatchKey(candidate.phone);
    int primaryIdx = -1;
    if (replaceId != null && replaceId.isNotEmpty) {
      primaryIdx = customers.indexWhere((c) => c.id == replaceId);
    }
    if (primaryIdx < 0 && candidate.id.isNotEmpty) {
      primaryIdx = customers.indexWhere((c) => c.id == candidate.id);
    }
    if (primaryIdx < 0 && key.isNotEmpty) {
      primaryIdx = customers.indexWhere((c) => phoneMatchKey(c.phone) == key);
    }

    if (primaryIdx >= 0) {
      final prev = customers[primaryIdx];
      final resolved = preferCandidateValues
          ? Customer(
              id: candidate.id.isNotEmpty ? candidate.id : prev.id,
              name: !isPlaceholderCustomerName(candidate.name) ? candidate.name : prev.name,
              phone: candidate.phone.isNotEmpty ? candidate.phone : prev.phone,
              email: candidate.email.isNotEmpty ? candidate.email : prev.email,
              gender: candidate.gender.isNotEmpty ? candidate.gender : prev.gender,
              dateOfBirth: candidate.dateOfBirth.isNotEmpty ? candidate.dateOfBirth : prev.dateOfBirth,
              visitsCount: candidate.visitsCount,
              totalSpent: candidate.totalSpent,
              loyaltyPoints: candidate.loyaltyPoints,
              membership: candidate.membership.isNotEmpty ? candidate.membership : 'Standard',
              formulaNotes: (candidate.formulaNotes ?? '').isNotEmpty ? candidate.formulaNotes : prev.formulaNotes,
              tag: candidate.tag.isNotEmpty ? candidate.tag : prev.tag,
              branchId: candidate.branchId.isNotEmpty ? candidate.branchId : prev.branchId,
              preferredStaff: candidate.preferredStaff.isNotEmpty ? candidate.preferredStaff : prev.preferredStaff,
              assignedStaffId: candidate.assignedStaffId.isNotEmpty ? candidate.assignedStaffId : prev.assignedStaffId,
              loyaltyCardNumber: candidate.loyaltyCardNumber.isNotEmpty ? candidate.loyaltyCardNumber : prev.loyaltyCardNumber,
              loyaltyStamps: candidate.loyaltyStamps,
              loyaltyLifetimePoints: candidate.loyaltyLifetimePoints,
              membershipPlanId: candidate.membershipPlanId,
              membershipExpiresAt: candidate.membershipExpiresAt,
            )
          : Customer(
              id: prev.id,
              name: isPlaceholderCustomerName(prev.name) && !isPlaceholderCustomerName(candidate.name)
                  ? candidate.name
                  : prev.name,
              phone: prev.phone.isNotEmpty ? prev.phone : candidate.phone,
              email: prev.email.isNotEmpty ? prev.email : candidate.email,
              gender: prev.gender.isNotEmpty ? prev.gender : candidate.gender,
              dateOfBirth: prev.dateOfBirth.isNotEmpty ? prev.dateOfBirth : candidate.dateOfBirth,
              visitsCount: prev.visitsCount,
              totalSpent: prev.totalSpent,
              loyaltyPoints: prev.loyaltyPoints,
              membership: prev.membership,
              formulaNotes: (prev.formulaNotes ?? '').isNotEmpty ? prev.formulaNotes : candidate.formulaNotes,
              tag: prev.tag,
              branchId: prev.branchId.isNotEmpty ? prev.branchId : candidate.branchId,
              preferredStaff: prev.preferredStaff.isNotEmpty ? prev.preferredStaff : candidate.preferredStaff,
              assignedStaffId: prev.assignedStaffId.isNotEmpty ? prev.assignedStaffId : candidate.assignedStaffId,
              loyaltyCardNumber: prev.loyaltyCardNumber.isNotEmpty ? prev.loyaltyCardNumber : candidate.loyaltyCardNumber,
              loyaltyStamps: prev.loyaltyStamps,
              loyaltyLifetimePoints: prev.loyaltyLifetimePoints,
              membershipPlanId: prev.membershipPlanId.isNotEmpty ? prev.membershipPlanId : candidate.membershipPlanId,
              membershipExpiresAt: prev.membershipExpiresAt ?? candidate.membershipExpiresAt,
            );

      final collapsed = <Customer>[];
      for (int i = 0; i < customers.length; i++) {
        if (i == primaryIdx) {
          collapsed.add(resolved);
          continue;
        }
        final row = customers[i];
        if (candidate.id.isNotEmpty && row.id == candidate.id) continue;
        if (replaceId != null && replaceId.isNotEmpty && row.id == replaceId) continue;
        if (key.isNotEmpty && phoneMatchKey(row.phone) == key) continue;
        collapsed.add(row);
      }
      customers
        ..clear()
        ..addAll(collapsed);
      return resolved;
    }

    customers.insert(0, candidate);
    return candidate;
  }

  static String _normalizeContactPhone(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) return digits.substring(digits.length - 10);
    if (digits.length >= 7) return digits;
    return '';
  }

  static String _normalizeContactEmail(String? raw) {
    final val = (raw ?? '').trim().toLowerCase();
    return val.contains('@') ? val : '';
  }

  static String _normalizeContactName(String? raw) {
    return (raw ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  bool _isStaffOrTeamCustomer(Customer c) {
    final cPhone = _normalizeContactPhone(c.phone);
    final cEmail = _normalizeContactEmail(c.email);
    final cName = _normalizeContactName(c.name);

    final teamPhones = <String>{};
    final teamEmails = <String>{};
    final membersByName = <String, List<List<String>>>{};

    for (final s in staff) {
      final sPhone = _normalizeContactPhone(s.phone);
      final sEmail = _normalizeContactEmail(s.email);
      final sName = _normalizeContactName(s.name);
      if (sPhone.isNotEmpty) teamPhones.add(sPhone);
      if (sEmail.isNotEmpty) teamEmails.add(sEmail);
      if (sName.isNotEmpty) {
        membersByName.putIfAbsent(sName, () => []).add([sPhone, sEmail]);
      }
    }

    final uEmail = _normalizeContactEmail(currentUserEmail);
    final uName = _normalizeContactName(currentUserName);
    if (uEmail.isNotEmpty) teamEmails.add(uEmail);
    if (uName.isNotEmpty) {
      membersByName.putIfAbsent(uName, () => []).add(['', uEmail]);
    }

    if (cPhone.isNotEmpty && teamPhones.contains(cPhone)) return true;
    if (cEmail.isNotEmpty && teamEmails.contains(cEmail)) return true;
    if (cName.isEmpty || !membersByName.containsKey(cName)) return false;
    if (cPhone.isEmpty && cEmail.isEmpty) return true;

    for (final m in membersByName[cName]!) {
      final mPhone = m[0];
      final mEmail = m[1];
      final phoneConflict = cPhone.isNotEmpty && mPhone.isNotEmpty && cPhone != mPhone;
      final emailConflict = cEmail.isNotEmpty && mEmail.isNotEmpty && cEmail != mEmail;
      if (phoneConflict || emailConflict) continue;
      if ((mPhone.isEmpty && mEmail.isEmpty) || cName.contains(' ')) {
        return true;
      }
    }
    return false;
  }

  bool _isOwnedByLinkedStaff(String? recordStaffId, String? recordStaffName) {
    final linked = linkedStaffProfile;
    if (linked == null) return false;
    final sid = (recordStaffId ?? '').trim();
    final sname = (recordStaffName ?? '').trim().toLowerCase();
    if (sid.isNotEmpty && sid == linked.id) return true;
    if (sname.isNotEmpty && sname == linked.name.trim().toLowerCase()) return true;
    return false;
  }

  bool _isInvoiceOwnedByLinkedStaff(Map<String, dynamic> inv) {
    if (_isOwnedByLinkedStaff(inv['staffId']?.toString(), inv['staffName']?.toString())) {
      return true;
    }
    final items = inv['items'];
    if (items is List) {
      for (final itm in items) {
        if (itm is Map && _isOwnedByLinkedStaff(itm['staffId']?.toString(), itm['staffName']?.toString())) {
          return true;
        }
      }
    }
    return false;
  }

  /// Customers strictly scoped to the active branch in multi-branch setups,
  /// excluding salon staff members and signed-in team users, and scoped to self for SALON_STAFF.
  List<Customer> get visibleCustomers {
    var list = customers.where((c) => !_isStaffOrTeamCustomer(c)).toList();
    final curBranchId = activeBranch?.id;
    if (curBranchId != null && curBranchId.isNotEmpty) {
      if (branches.length <= 1) {
        list = list.where((c) => c.hasActiveMembership || c.branchId.isEmpty || c.branchId == curBranchId).toList();
      } else {
        list = list.where((c) => c.branchId == curBranchId).toList();
      }
    }
    if (isSalonStaff) {
      final linked = linkedStaffProfile;
      if (linked == null) return const [];
      final linkedName = linked.name.trim().toLowerCase();
      final ownedNames = <String>{};
      final ownedPhones = <String>{};
      for (final a in branchAppointments) {
        if (a.customerName.trim().isNotEmpty) ownedNames.add(a.customerName.trim().toLowerCase());
        if (a.customerPhone.trim().isNotEmpty) ownedPhones.add(a.customerPhone.replaceAll(RegExp(r'\D'), ''));
      }
      for (final inv in branchInvoices) {
        final cn = (inv['customerName'] ?? '').toString().trim().toLowerCase();
        final cp = (inv['customerPhone'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
        if (cn.isNotEmpty) ownedNames.add(cn);
        if (cp.isNotEmpty) ownedPhones.add(cp);
      }
      list = list.where((c) {
        if (c.assignedStaffId.isNotEmpty && c.assignedStaffId == linked.id) return true;
        if (c.preferredStaff.trim().toLowerCase() == linkedName) return true;
        final cPhone = c.phone.replaceAll(RegExp(r'\D'), '');
        if (cPhone.length >= 10 && ownedPhones.any((p) => p.endsWith(cPhone.substring(cPhone.length - 10)))) {
          return true;
        }
        return ownedNames.contains(c.name.trim().toLowerCase());
      }).toList();
    }
    return list;
  }

  /// Branch-filtered appointments (scoped to self for SALON_STAFF)
  List<Appointment> get branchAppointments {
    final curBranchId = activeBranch?.id;
    Iterable<Appointment> list = appointments;
    if (curBranchId != null && curBranchId.isNotEmpty) {
      if (branches.length <= 1) {
        list = list.where((a) => a.branchId.isEmpty || a.branchId == curBranchId || a.branchId == 'Flagship');
      } else {
        list = list.where((a) => a.branchId == curBranchId);
      }
    }
    if (isSalonStaff) {
      list = list.where((a) =>
          _isOwnedByLinkedStaff(a.staffId, a.staffName) ||
          a.visitServices.any((vs) => _isOwnedByLinkedStaff(vs.staffId, vs.staffName)));
    }
    return list.toList();
  }

  /// Branch-filtered invoices (scoped to self for SALON_STAFF)
  List<Map<String, dynamic>> get branchInvoices {
    final curBranchId = activeBranch?.id;
    Iterable<Map<String, dynamic>> list = invoices;
    if (curBranchId != null && curBranchId.isNotEmpty) {
      list = list.where((inv) {
        final bId = (inv['branchId'] ?? inv['branch_id'] ?? '').toString();
        if (branches.length <= 1) return bId.isEmpty || bId == curBranchId;
        return bId == curBranchId;
      });
    }
    if (isSalonStaff) {
      list = list.where(_isInvoiceOwnedByLinkedStaff);
    }
    return list.toList();
  }

  /// Branch-filtered expenses
  List<ExpenseItem> get branchExpenses {
    final curBranchId = activeBranch?.id;
    if (curBranchId == null || curBranchId.isEmpty) return expenses;
    if (branches.length <= 1) {
      return expenses.where((e) => e.branchId.isEmpty || e.branchId == curBranchId).toList();
    }
    return expenses.where((e) => e.branchId == curBranchId).toList();
  }

  /// Branch-filtered staff members (scoped strictly to linked staff for SALON_STAFF)
  List<StaffMember> get branchStaff {
    final curBranchId = activeBranch?.id;
    List<StaffMember> list;
    if (curBranchId == null || curBranchId.isEmpty) {
      list = staff;
    } else if (branches.length <= 1) {
      list = staff.where((s) => s.branchId.isEmpty || s.branchId == curBranchId).toList();
    } else {
      list = staff.where((s) => s.branchId == curBranchId).toList();
    }
    if (isSalonStaff) {
      final linked = linkedStaffProfile;
      return linked != null ? [linked] : const [];
    }
    return list;
  }

  /// Branch-filtered in-salon walk-ins & chair occupants
  List<InSalonClient> get branchInSalonClients {
    final curBranchId = activeBranch?.id;
    Iterable<InSalonClient> list = inSalonClients;
    if (curBranchId != null && curBranchId.isNotEmpty && branches.length > 1) {
      list = list.where((c) => c.branchId == curBranchId);
    }
    if (isSalonStaff) {
      list = list.where((c) =>
          _isOwnedByLinkedStaff(null, c.assignedStaff) ||
          c.visitServices.any((vs) => _isOwnedByLinkedStaff(vs.staffId, vs.staffName)));
    }
    return list.toList();
  }

  /// Branch-filtered stylists / service providers (excludes Receptionist & Front Desk)
  List<StaffMember> get branchStylists {
    return branchStaff.where((s) {
      final r = s.role.trim().toLowerCase();
      return !r.contains('receptionist') && !r.contains('front desk');
    }).toList();
  }

  double get branchTotalExpenses => branchExpenses.fold(0.0, (sum, e) => sum + e.amount);

  void recalculateBranchMetrics() {
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);

    final branchInvs = branchInvoices;
    double revToday = 0.0;
    int completedCount = 0;
    for (final inv in branchInvs) {
      final status = (inv['status'] ?? '').toString().toLowerCase();
      if (status != 'paid') continue;
      final parsedDt = parseBackendDate(
        inv['paidAt'] ?? inv['paid_at'] ?? inv['createdAt'] ?? inv['created_at'],
      );
      final rawDateFallback = (inv['date'] ?? '').toString().toLowerCase();
      final isTodayBill = parsedDt != null
          ? isSameLocalDay(parsedDt, now)
          : rawDateFallback.contains('today') || rawDateFallback.startsWith(todayStr);
      if (isTodayBill) {
        revToday += (inv['grandTotal'] is num) ? (inv['grandTotal'] as num).toDouble() : 0.0;
        completedCount += 1;
      }
    }

    final branchAppts = branchAppointments;
    todayRevenue = revToday;
    todayAppointmentsCount = branchAppts.where((a) => DateFormat('yyyy-MM-dd').format(a.time) == todayStr).length;
    todayClientsCount = visibleCustomers.length;
    staffCompletedCount = completedCount;
    todayProfit = (revToday - branchTotalExpenses).clamp(0.0, double.infinity);
  }

  void setActiveBranch(SalonBranch? branch) {
    if (!canSwitchBranch) {
      debugPrint("Branch switch blocked: Receptionists are locked to their assigned branch.");
      return;
    }
    activeBranch = branch;
    posCart.clear();
    posSelectedCustomer = null;
    activeBillingClient = null;
    discountAmount = 0.0;
    _syncActiveBranchSnapshot();
    _rebuildSeats(salonChairs);
    _applyBranchPricingToCatalog();
    recalculateBranchMetrics();
    notifyListeners();
  }

  void _applyBranchPricingToCatalog() {
    final bId = activeBranch?.id;
    for (int i = 0; i < catalog.length; i++) {
      catalog[i] = catalog[i].resolvedForBranch(bId);
    }
  }

  Future<Map<String, dynamic>> inviteReceptionist({
    required String email,
    String? branchId,
    String role = 'SALON_RECEPTIONIST',
  }) async {
    return await api.createReceptionistInvitation(
      email: email,
      branchId: branchId,
      role: role,
    );
  }

  int get inSalonActiveCount => branchInSalonClients.where((c) => c.status == "In Salon").length;
  int get waitingClientsCount => branchInSalonClients.where((c) => c.status == "Waiting").length;
  int get seatsInUseCount => seats.where((s) => s.isInUse).length;
  int get seatsAvailableCount => seats.where((s) => !s.isInUse).length;

  int get totalInventoryItemsCount => inventory.fold(0, (sum, i) => sum + i.stock);
  List<InventoryItem> get lowStockInventoryItems => inventory.where((i) => i.isLowStock).toList();
  int get lowStockInventoryCount => lowStockInventoryItems.length;

  double get totalExpenses => branchTotalExpenses;

  double get cartSubtotal => posCart.fold(0.0, (sum, item) => sum + (item.price * item.quantity));
  double get cartTax => 0.0; // Tax removed - owner sets prices and custom discounts directly
  double get cartTotalPayable => (cartSubtotal - discountAmount).clamp(0, double.infinity);

  void setDiscountAmount(double amount) {
    discountAmount = amount.clamp(0.0, cartSubtotal);
    notifyListeners();
  }

  void setDiscountPercent(double percent) {
    final pct = percent.clamp(0.0, 100.0);
    discountAmount = ((cartSubtotal * pct) / 100.0).roundToDouble();
    notifyListeners();
  }

  void updateCartQuantity(String serviceId, int delta) {
    final idx = posCart.indexWhere((c) => c.id == serviceId || c.service.id == serviceId);
    if (idx >= 0) {
      updateCartItemQuantityAt(idx, delta);
    }
  }

  void updateCartItemQuantityAt(int index, int delta) {
    if (index < 0 || index >= posCart.length) return;
    final newQty = posCart[index].quantity + delta;
    if (newQty <= 0) {
      posCart.removeAt(index);
    } else {
      posCart[index].quantity = newQty;
    }
    notifyListeners();
  }

  void updateCartItemStylist(int index, {required String staffId, required String staffName}) {
    if (index < 0 || index >= posCart.length) return;
    if (isSalonStaff && linkedStaffProfile != null) {
      posCart[index].staffId = linkedStaffProfile!.id;
      posCart[index].staffName = linkedStaffProfile!.name;
      notifyListeners();
      return;
    }
    posCart[index].staffId = staffId;
    posCart[index].staffName = staffName;
    notifyListeners();
  }

  void addServiceToCart(ServiceItem service, {String? staffId, String? staffName}) {
    final selfLocked = isSalonStaff ? linkedStaffProfile : null;
    final matchedSt = selfLocked ?? _resolveStaffMember(staffId, staffName);
    final effStaffId = matchedSt?.id ?? (staffId ?? '').trim();
    final effStaffName = matchedSt?.name ?? (staffName ?? '').trim();

    final idx = posCart.indexWhere((c) =>
        !c.isProduct &&
        c.id == service.id &&
        (c.staffId ?? '').trim() == effStaffId &&
        (c.staffName ?? '').trim().toLowerCase() == effStaffName.toLowerCase());
    if (idx >= 0) {
      posCart[idx].quantity += 1;
    } else {
      posCart.add(CartItem(
        service: service,
        type: 'service',
        staffId: effStaffId.isNotEmpty ? effStaffId : null,
        staffName: effStaffName.isNotEmpty ? effStaffName : null,
      ));
    }
    notifyListeners();
  }

  void addProductToCart(InventoryItem product, {String? staffId, String? staffName}) {
    final selfLocked = isSalonStaff ? linkedStaffProfile : null;
    final matchedSt = selfLocked ?? _resolveStaffMember(staffId, staffName);
    final effStaffId = matchedSt?.id ?? (staffId ?? '').trim();
    final effStaffName = matchedSt?.name ?? (staffName ?? '').trim();

    final idx = posCart.indexWhere((c) =>
        c.isProduct &&
        c.id == product.id &&
        (c.staffId ?? '').trim() == effStaffId &&
        (c.staffName ?? '').trim().toLowerCase() == effStaffName.toLowerCase());
    if (idx >= 0) {
      posCart[idx].quantity += 1;
    } else {
      posCart.add(CartItem(
        product: product,
        type: 'product',
        staffId: effStaffId.isNotEmpty ? effStaffId : null,
        staffName: effStaffName.isNotEmpty ? effStaffName : null,
      ));
    }
    notifyListeners();
  }

  Future<void> addProduct(InventoryItem item) async {
    inventory.insert(0, item);
    notifyListeners();
    try {
      final created = await api.createInventoryItem({
        'name': item.name,
        'category': item.category,
        'retailPrice': item.price,
        'sellingPrice': item.price,
        'currentStock': item.stock,
        'baselineStock': item.baselineStock,
        'minThreshold': item.minAlert,
        'brand': item.sizeVolume,
        'unit': item.unit,
        if (activeBranch?.id != null && activeBranch!.id.isNotEmpty) 'branchId': activeBranch!.id,
      });
      final idx = inventory.indexOf(item);
      if (idx >= 0) inventory[idx] = InventoryItem.fromJson(created);
      notifyListeners();
    } catch (e) {
      debugPrint('Error creating product: ');
    }
  }

  Future<void> adjustInventoryStock(String itemId, int newStock) async {
    final idx = inventory.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;
    final prevStock = inventory[idx].stock;
    final clamped = newStock < 0 ? 0 : newStock;
    final delta = clamped - prevStock;
    if (delta == 0) return;

    if (clamped > inventory[idx].baselineStock) {
      inventory[idx].baselineStock = clamped;
    }
    inventory[idx].stock = clamped;
    notifyListeners();
    try {
      final updated = await api.adjustInventoryStock(
        itemId,
        delta,
        reason: delta > 0 ? 'manual_restock' : 'manual_adjustment',
      );
      final apiStock = (updated['currentStock'] is num)
          ? (updated['currentStock'] as num).toInt()
          : int.tryParse('${updated['currentStock']}') ?? clamped;
      final rawApiBase = updated['baselineStock'];
      final apiBase = (rawApiBase is num)
          ? rawApiBase.toInt()
          : int.tryParse('${rawApiBase ?? ''}');
      inventory[idx].stock = apiStock;
      if (apiBase != null && apiBase > 0) {
        inventory[idx].baselineStock = apiBase;
      } else if (apiStock > inventory[idx].baselineStock) {
        inventory[idx].baselineStock = apiStock;
      }
      notifyListeners();
    } catch (e) {
      inventory[idx].stock = prevStock;
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  void addPackage(PackageItem pkg) {
    packages.insert(0, pkg);
    notifyListeners();
  }

  void clearCart() {
    posCart.clear();
    discountAmount = 0.0;
    tipAmount = 0.0;
    notifyListeners();
  }

  void setPosCustomer(Customer? customer) {
    posSelectedCustomer = customer;
    notifyListeners();
  }

  double tipAmount = 0.0;

  Future<Map<String, dynamic>> completePayment({
    required String method,
    double? amount,
    String? invoiceNumber,
    String? staffName,
    Map<String, double>? splitBreakdown,
    int loyaltyPointsRedeemed = 0,
    bool applyMembershipDiscount = true,
    double tipAmount = 0.0,
    String status = 'paid',
    String? notes,
  }) async {
    final normalizedStatus = status.trim().toLowerCase() == 'pending' ? 'pending' : 'paid';
    final isPaid = normalizedStatus == 'paid';
    final safeTip = tipAmount > 0 ? tipAmount : 0.0;
    final cleanNotes = (notes ?? '').trim();
    final total = amount ?? (cartTotalPayable + safeTip);
    final effectiveCustomerName = posSelectedCustomer?.name ??
        (activeBillingClient?.customerName.isNotEmpty == true ? activeBillingClient!.customerName : 'Walk-in Guest');
    final effectiveCustomerPhone = posSelectedCustomer?.phone ??
        (activeBillingClient?.phone ?? '');
    final effectiveApptId = activeBillingAppointmentId ?? activeBillingClient?.backendAppointmentId;
    final itemsPayload = posCart.isNotEmpty
        ? posCart.map((c) {
            final resolvedSvc = !c.isProduct ? _resolveCatalogService(c.id, c.name) : null;
            final resolvedProd = c.isProduct ? _resolveInventoryProduct(c.id, c.name) : null;
            final resolvedId = resolvedSvc?.id ?? resolvedProd?.id;
            final resolvedSt = _resolveStaffMember(c.staffId, c.staffName ?? staffName);
            return <String, dynamic>{
              if (resolvedId != null && resolvedId.isNotEmpty) 'id': resolvedId,
              if (resolvedSvc != null) 'serviceId': resolvedSvc.id,
              if (resolvedProd != null) 'productId': resolvedProd.id,
              'name': c.name,
              'price': c.price,
              'quantity': c.quantity,
              'type': c.type,
              'category': c.category,
              if (resolvedSt != null) 'staffId': resolvedSt.id else if ((c.staffId ?? '').isNotEmpty) 'staffId': c.staffId,
              'staffName': resolvedSt?.name ?? c.staffName ?? staffName ?? '',
            };
          }).toList()
        : [
            {'name': 'Salon Service', 'price': total, 'quantity': 1, 'type': 'service', 'staffName': staffName ?? ''}
          ];

    final invNum = invoiceNumber?.isNotEmpty == true
        ? invoiceNumber!
        : 'RVX-${salonSlug.isNotEmpty ? salonSlug.toUpperCase() : "POS"}-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000000}';

    Map<String, dynamic>? res;
    final effectiveUpi = (activeBranch?.upiId.isNotEmpty == true) ? activeBranch!.upiId : salonUpiId;
    LocationFix? billFix;
    if (isSalonStaff && isGeofenceActive) {
      try {
        billFix = await LocationService.getCurrentLocation();
        lastLocationFix = billFix;
      } catch (_) {
        billFix = lastLocationFix;
      }
    }
    try {
      res = await api.createInvoice({
        'invoiceNumber': invNum,
        if (effectiveUpi.isNotEmpty) 'upiId': effectiveUpi,
        if (effectiveApptId != null && effectiveApptId.isNotEmpty) 'appointmentId': effectiveApptId,
        if (posSelectedCustomer != null && !posSelectedCustomer!.id.startsWith('tmp_'))
          'customerId': posSelectedCustomer!.id,
        'customerName': effectiveCustomerName,
        'customerPhone': effectiveCustomerPhone,
        if (posSelectedCustomer != null && posSelectedCustomer!.gender.isNotEmpty)
          'gender': posSelectedCustomer!.gender,
        if (posSelectedCustomer != null && posSelectedCustomer!.dateOfBirth.isNotEmpty)
          'dob': posSelectedCustomer!.dateOfBirth,
        if (staffName != null && staffName.isNotEmpty) 'staffName': staffName,
        'items': itemsPayload,
        'subtotal': posCart.isNotEmpty ? cartSubtotal : (total - safeTip).clamp(0.0, double.infinity),
        'discountAmount': discountAmount,
        if (safeTip > 0) 'tipAmount': safeTip,
        'applyMembershipDiscount': applyMembershipDiscount,
        if (loyaltyPointsRedeemed > 0) 'loyaltyPointsRedeemed': loyaltyPointsRedeemed,
        'taxPercent': 0.0,
        'paymentMethod': method,
        if (splitBreakdown != null && splitBreakdown.isNotEmpty) 'splitBreakdown': splitBreakdown,
        'status': normalizedStatus,
        if (cleanNotes.isNotEmpty) 'notes': cleanNotes,
        'branchId': activeBranch?.id ?? '',
        if (billFix != null) ...billFix.toPayload(),
      });
    } catch (e) {
      debugPrint("createInvoice failed: $e");
      rethrow;
    }

    final invRecord = <String, dynamic>{
      'invoiceNumber': invNum,
      'branchId': activeBranch?.id ?? '',
      if (effectiveApptId != null && effectiveApptId.isNotEmpty) 'appointmentId': effectiveApptId,
      'customerName': effectiveCustomerName,
      'customerPhone': effectiveCustomerPhone,
      if (staffName != null && staffName.isNotEmpty) 'staffName': staffName,
      'items': itemsPayload,
      'subtotal': posCart.isNotEmpty ? cartSubtotal : (total - safeTip).clamp(0.0, double.infinity),
      'discountAmount': discountAmount,
      'tipAmount': safeTip,
      'taxAmount': 0.0,
      'grandTotal': total,
      'paymentMethod': method,
      if (splitBreakdown != null && splitBreakdown.isNotEmpty) 'splitBreakdown': splitBreakdown,
      'status': normalizedStatus,
      if (cleanNotes.isNotEmpty) 'notes': cleanNotes,
      'date': 'Today, ${DateFormat('hh:mm a').format(DateTime.now())}',
      if (isPaid) 'paidAt': DateTime.now().toIso8601String(),
      'createdAt': DateTime.now().toIso8601String(),
    };
    invRecord.addAll(res);
    invoices.removeWhere((i) => i['invoiceNumber'] == invNum);
    invoices.insert(0, invRecord);

    if (isPaid) {
      // Credit individual staff daily work done immediately in local state (excluding tip)
      final double baseSub = posCart.isNotEmpty ? cartSubtotal : (total - safeTip).clamp(0.0, double.infinity);
      final double netServiceTotal = (total - safeTip).clamp(0.0, double.infinity);
      final double netScale = (baseSub > 0 && netServiceTotal >= 0) ? (netServiceTotal / baseSub) : 1.0;
      final Map<String, double> localRevCreditsById = {};
      final Map<String, int> localSvcCreditsById = {};
      for (final itm in itemsPayload) {
        final matchedSt = _resolveStaffMember(
          itm['staffId']?.toString(),
          (itm['staffName'] ?? '').toString(),
        );
        if (matchedSt == null) continue;
        final qty = (itm['quantity'] is num) ? (itm['quantity'] as num).toInt() : 1;
        final price = (itm['price'] is num) ? (itm['price'] as num).toDouble() : 0.0;
        localRevCreditsById[matchedSt.id] =
            (localRevCreditsById[matchedSt.id] ?? 0.0) + (price * qty * netScale);
        if (itm['type'] != 'product') {
          localSvcCreditsById[matchedSt.id] = (localSvcCreditsById[matchedSt.id] ?? 0) + qty;
        }
      }
      if (localRevCreditsById.isEmpty && staffName != null && staffName.trim().isNotEmpty) {
        final matchedSt = _resolveStaffMember(null, staffName);
        if (matchedSt != null) {
          localRevCreditsById[matchedSt.id] = netServiceTotal;
          localSvcCreditsById[matchedSt.id] = 1;
        }
      }
      for (final st in staff) {
        if (localRevCreditsById.containsKey(st.id)) {
          st.serviceRevenue += localRevCreditsById[st.id]!;
          final addSvc = localSvcCreditsById[st.id] ?? 0;
          st.servicesCount += addSvc;
          st.assignedServicesCount += addSvc;
        }
      }

      if (posCart.isNotEmpty) {
        for (final c in posCart) {
          if (!c.isProduct) continue;
          final resolvedProd = _resolveInventoryProduct(c.id, c.name);
          if (resolvedProd != null) {
            resolvedProd.stock = (resolvedProd.stock - c.quantity).clamp(0, 999999);
          }
        }
      }
    }

    if (res['customer'] is Map) {
      _upsertLocalCustomer(
        Customer.fromJson(Map<String, dynamic>.from(res['customer'] as Map)),
        preferCandidateValues: true,
      );
    } else if (isPaid &&
        !isPlaceholderCustomerName(effectiveCustomerName) &&
        phoneMatchKey(effectiveCustomerPhone).isNotEmpty) {
      final walkInCand = Customer(
        id: 'cst_${DateTime.now().millisecondsSinceEpoch}',
        name: effectiveCustomerName.trim(),
        phone: effectiveCustomerPhone.trim(),
        email: '',
        visitsCount: 1,
        totalSpent: total,
        loyaltyPoints: 50 + (total * 0.05).round(),
        branchId: activeBranch?.id ?? '',
        preferredStaff: staffName ?? '',
      );
      if (!_isStaffOrTeamCustomer(walkInCand)) {
        _upsertLocalCustomer(walkInCand, preferCandidateValues: false);
      }
    }

    recalculateBranchMetrics();

    // Reset customer selection & billing session cleanly
    posSelectedCustomer = null;
    discountAmount = 0.0;
    this.tipAmount = 0.0;
    if (effectiveApptId != null && effectiveApptId.isNotEmpty) {
      updateAppointmentStatus(effectiveApptId, 'Completed').catchError((_) {});
    }
    if (activeBillingClient != null) {
      final client = activeBillingClient!;
      client.status = "Completed";
      for (final vs in client.visitServices) {
        vs.status = "done";
      }
      if (!client.id.startsWith('ins_') && client.id != effectiveApptId) {
        updateAppointmentStatus(client.id, 'Completed').catchError((_) {});
      }
      final seatIdx = seats.indexWhere((s) => s.id == client.seatId);
      if (seatIdx >= 0) {
        seats[seatIdx].isInUse = false;
        seats[seatIdx].currentClientId = null;
        seats[seatIdx].currentClientName = null;
      }
      activeBillingClient = null;
    }
    activeBillingAppointmentId = null;

    clearCart();
    notifyListeners();

    // Run workspace refresh in background non-blocking
    syncWorkspace().catchError((e) {
      debugPrint("Background sync notice: $e");
    });
    return invRecord;
  }

  Future<void> addAppointment(Appointment appt) async {
    final effectiveBranchId = appt.branchId.isNotEmpty
        ? appt.branchId
        : (activeBranch?.id ?? 'Flagship');
    final isBlock = appt.status.toLowerCase().contains('block');
    final existingCust = !isBlock ? findCustomerByPhone(appt.customerPhone) : null;
    String? tempCustId;
    if (!isBlock &&
        existingCust == null &&
        !isPlaceholderCustomerName(appt.customerName) &&
        phoneMatchKey(appt.customerPhone).isNotEmpty) {
      final candidate = Customer(
        id: 'cst_${DateTime.now().millisecondsSinceEpoch}',
        name: appt.customerName.trim(),
        phone: appt.customerPhone.trim(),
        email: '',
        visitsCount: 0,
        totalSpent: 0,
        loyaltyPoints: 50,
        tag: 'Appointment',
        branchId: effectiveBranchId,
        preferredStaff: appt.staffName,
      );
      if (!_isStaffOrTeamCustomer(candidate)) {
        final inserted = _upsertLocalCustomer(candidate);
        if (inserted.id == candidate.id) tempCustId = candidate.id;
      }
    }
    final resolvedCustomerId = (appt.customerId.isNotEmpty &&
            !appt.customerId.startsWith('tmp_') &&
            appt.customerId != 'cst_walkin')
        ? appt.customerId
        : (existingCust?.id ?? '');

    final apptToSave = Appointment(
      id: appt.id,
      customerId: resolvedCustomerId,
      customerName: appt.customerName,
      customerPhone: appt.customerPhone,
      serviceId: appt.serviceId,
      serviceName: appt.serviceName,
      staffId: appt.staffId,
      staffName: appt.staffName,
      time: appt.time,
      durationMinutes: appt.durationMinutes,
      price: appt.price,
      status: appt.status,
      notes: appt.notes,
      branchId: effectiveBranchId,
      visitServices: appt.visitServices,
    );
    appointments.insert(0, apptToSave);
    notifyListeners();
    try {
      final created = await api.createAppointment({
        if (apptToSave.customerId.isNotEmpty) 'customerId': apptToSave.customerId,
        'customerName': apptToSave.customerName,
        'customerPhone': apptToSave.customerPhone,
        if (apptToSave.serviceId.isNotEmpty) 'serviceId': apptToSave.serviceId,
        'serviceName': apptToSave.serviceName,
        if (apptToSave.staffId.isNotEmpty) 'staffId': apptToSave.staffId,
        'staffName': apptToSave.staffName,
        'date': DateFormat('yyyy-MM-dd').format(apptToSave.time),
        'startTime': DateFormat('HH:mm').format(apptToSave.time),
        'durationMinutes': apptToSave.durationMinutes,
        'price': apptToSave.price,
        'status': apptToSave.status.toLowerCase().replaceAll(' ', '_'),
        'notes': apptToSave.notes,
        'source': 'mobile_app',
        'branchId': effectiveBranchId,
      });
      if (created['customer'] is Map) {
        _upsertLocalCustomer(
          Customer.fromJson(Map<String, dynamic>.from(created['customer'] as Map)),
          replaceId: tempCustId,
          preferCandidateValues: true,
        );
      }
      final idx = appointments.indexOf(apptToSave);
      if (idx >= 0) appointments[idx] = Appointment.fromJson(created);
      recalculateBranchMetrics();
      notifyListeners();
    } catch (e) {
      appointments.remove(apptToSave);
      if (tempCustId != null) {
        customers.removeWhere((c) => c.id == tempCustId);
      }
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  void recordPublicAppointment(Appointment appt, {Map<String, dynamic>? customerJson}) {
    if (customerJson != null) {
      _upsertLocalCustomer(Customer.fromJson(customerJson), preferCandidateValues: true);
    } else if (!isPlaceholderCustomerName(appt.customerName) &&
        phoneMatchKey(appt.customerPhone).isNotEmpty) {
      final candidate = Customer(
        id: appt.customerId.isNotEmpty ? appt.customerId : 'cst_${DateTime.now().millisecondsSinceEpoch}',
        name: appt.customerName.trim(),
        phone: appt.customerPhone.trim(),
        email: '',
        visitsCount: 0,
        totalSpent: 0,
        loyaltyPoints: 50,
        tag: 'Online Booking',
        branchId: appt.branchId.isNotEmpty ? appt.branchId : (activeBranch?.id ?? ''),
        preferredStaff: appt.staffName,
      );
      if (!_isStaffOrTeamCustomer(candidate)) {
        _upsertLocalCustomer(candidate, preferCandidateValues: false);
      }
    }
    appointments.removeWhere((a) => a.id == appt.id);
    appointments.insert(0, appt);
    recalculateBranchMetrics();
    notifyListeners();
  }

  Future<Appointment> updateAppointmentDetails(Appointment updated) async {
    final idx = appointments.indexWhere((a) => a.id == updated.id);
    final previous = idx >= 0 ? appointments[idx] : null;
    if (idx >= 0) {
      appointments[idx] = updated;
      notifyListeners();
    }
    try {
      final res = await api.updateAppointment(updated.id, {
        'date': DateFormat('yyyy-MM-dd').format(updated.time),
        'startTime': DateFormat('HH:mm').format(updated.time),
        'durationMinutes': updated.durationMinutes,
        'staffName': updated.staffName,
        'status': updated.status.toLowerCase().replaceAll(' ', '_'),
        'notes': updated.notes,
        if (updated.branchId.isNotEmpty) 'branchId': updated.branchId,
      });
      final saved = Appointment.fromJson(res);
      if (idx >= 0) appointments[idx] = saved;
      recalculateBranchMetrics();
      notifyListeners();
      return saved;
    } catch (e) {
      if (idx >= 0 && previous != null) {
        appointments[idx] = previous;
      }
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateAppointmentStatus(String id, String newStatus) async {
    final idx = appointments.indexWhere((a) => a.id == id);
    final previous = idx >= 0 ? appointments[idx].status : null;
    if (idx >= 0) {
      appointments[idx].status = newStatus;
      notifyListeners();
    }
    try {
      await api.updateAppointmentStatus(id, newStatus.toLowerCase().replaceAll(' ', '_'));
    } catch (e) {
      if (idx >= 0 && previous != null) {
        appointments[idx].status = previous;
      }
      lastSyncError = e.toString();
      notifyListeners();
    }
  }

  Future<Customer> addCustomer(Customer customer) async {
    final effectiveBranchId = customer.branchId.isNotEmpty
        ? customer.branchId
        : (activeBranch?.id ?? '');
    final customerToSave = customer.copyWith(branchId: effectiveBranchId);
    final existing = findCustomerByPhone(customerToSave.phone);
    final resolvedLocal = _upsertLocalCustomer(
      customerToSave,
      preferCandidateValues: false,
    );
    notifyListeners();
    try {
      final created = await api.createCustomer({
        'name': customerToSave.name,
        'phone': customerToSave.phone,
        'email': customerToSave.email,
        'gender': customerToSave.gender,
        'birthday': customerToSave.dateOfBirth,
        'dob': customerToSave.dateOfBirth,
        'formulaNotes': customerToSave.formulaNotes ?? '',
        'vipTier': customerToSave.membership,
        'branchId': effectiveBranchId,
        'merge': true,
      });
      final saved = _upsertLocalCustomer(
        Customer.fromJson(created),
        replaceId: existing?.id ?? resolvedLocal.id,
        preferCandidateValues: true,
      );
      recalculateBranchMetrics();
      notifyListeners();
      return saved;
    } catch (e) {
      lastSyncError = e.toString();
      notifyListeners();
      return resolvedLocal;
    }
  }

  Future<Customer?> ensureCustomerInCrm({
    required String name,
    required String phone,
    String gender = 'Female',
    String dateOfBirth = '',
    String preferredStaff = '',
    String tag = 'Client',
  }) async {
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final existing = findCustomerByPhone(cleanPhone);
    if (existing != null) {
      return existing;
    }
    if (isPlaceholderCustomerName(cleanName) || phoneMatchKey(cleanPhone).isEmpty) {
      return null;
    }
    final cand = Customer(
      id: 'cst_${DateTime.now().millisecondsSinceEpoch}',
      name: cleanName,
      phone: cleanPhone,
      email: '',
      gender: gender,
      dateOfBirth: dateOfBirth,
      visitsCount: 0,
      totalSpent: 0.0,
      loyaltyPoints: 50,
      tag: tag,
      branchId: activeBranch?.id ?? '',
      preferredStaff: preferredStaff,
    );
    if (_isStaffOrTeamCustomer(cand)) return null;
    return await addCustomer(cand);
  }

  Future<Map<String, dynamic>> importCustomers(
    List<Map<String, dynamic>> customersList, {
    String duplicateStrategy = 'merge',
  }) async {
    try {
      final res = await api.importCustomers(
        customersList,
        duplicateStrategy: duplicateStrategy,
        branchId: activeBranch?.id,
      );
      await syncWorkspace();
      return res;
    } catch (e) {
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<Customer> updateCustomerDetails(
    String customerId, {
    String? name,
    String? phone,
    String? email,
    String? gender,
    String? dateOfBirth,
    String? membership,
    int? loyaltyPoints,
    String? preferredStaff,
    String? formulaNotes,
    String? branchId,
  }) async {
    final payload = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      if (phone != null) 'phone': phone.trim(),
      if (email != null) 'email': email.trim(),
      if (gender != null) 'gender': gender.trim(),
      if (dateOfBirth != null) 'birthday': dateOfBirth.trim(),
      if (membership != null) 'vipTier': membership.trim(),
      if (loyaltyPoints != null) 'loyaltyPoints': loyaltyPoints,
      if (preferredStaff != null) 'preferredStaff': preferredStaff.trim(),
      if (formulaNotes != null) 'formulaNotes': formulaNotes,
      if (branchId != null && branchId.isNotEmpty) 'branchId': branchId,
    };

    final updatedJson = await api.updateCustomer(customerId, payload);
    final updated = Customer.fromJson(updatedJson);
    final idx = customers.indexWhere((c) => c.id == customerId);
    if (idx >= 0) {
      customers[idx] = updated;
    } else {
      customers.insert(0, updated);
    }
    if (posSelectedCustomer?.id == customerId) {
      posSelectedCustomer = updated;
    }
    notifyListeners();
    return updated;
  }

  Future<void> updateCustomerFormula(String customerId, String formulaNotes) async {
    final idx = customers.indexWhere((c) => c.id == customerId);
    if (idx >= 0) {
      final old = customers[idx];
      customers[idx] = old.copyWith(formulaNotes: formulaNotes);
      notifyListeners();
      try {
        await api.updateCustomer(customerId, {'formulaNotes': formulaNotes});
      } catch (e) {
        lastSyncError = e.toString();
        notifyListeners();
      }
    }
  }

  Future<void> updateCustomerMembership(String customerId, String newMembership, {int? loyaltyPoints}) async {
    final idx = customers.indexWhere((c) => c.id == customerId);
    if (idx >= 0) {
      final old = customers[idx];
      customers[idx] = old.copyWith(
        membership: newMembership,
        loyaltyPoints: loyaltyPoints ?? old.loyaltyPoints,
      );
      if (posSelectedCustomer?.id == customerId) {
        posSelectedCustomer = customers[idx];
      }
      notifyListeners();
      try {
        final Map<String, dynamic> body = {'vipTier': newMembership};
        if (loyaltyPoints != null) {
          body['loyaltyPoints'] = loyaltyPoints;
        }
        await api.updateCustomer(customerId, body);
      } catch (e) {
        lastSyncError = e.toString();
        notifyListeners();
      }
    }
  }

  Future<bool> addStaff(StaffMember staffMember) async {
    staff.add(staffMember);
    notifyListeners();
    try {
      final created = await api.createStaff({
        'name': staffMember.name,
        'role': staffMember.role,
        'phone': staffMember.phone,
        'email': staffMember.email,
        'commissionRate': staffMember.commissionRate * 100.0,
        if (staffMember.systemRole.isNotEmpty) 'systemRole': staffMember.systemRole,
        if (staffMember.salaryType.isNotEmpty) 'salaryType': staffMember.salaryType,
        if (staffMember.baseSalary > 0) 'baseSalary': staffMember.baseSalary,
        if (staffMember.payCycle.isNotEmpty) 'payCycle': staffMember.payCycle,
        if (staffMember.payoutUpi.isNotEmpty) 'payoutUpi': staffMember.payoutUpi,
        if (staffMember.branchId.isNotEmpty) 'branchId': staffMember.branchId
        else if (activeBranch?.id != null && activeBranch!.id.isNotEmpty) 'branchId': activeBranch!.id,
      });
      final createdId = (created['id'] ?? '').toString();
      if (createdId.isNotEmpty) {
        _staffIdAliases[staffMember.id] = createdId;
      }
      final idx = staff.indexOf(staffMember);
      if (idx >= 0) staff[idx] = StaffMember.fromJson(created);
      notifyListeners();
      return true;
    } catch (e) {
      staff.remove(staffMember);
      lastSyncError = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<StaffMember> updateStaff(
    String staffId, {
    String? name,
    String? role,
    String? phone,
    String? email,
    double? commissionRate,
    String? branchId,
    String? systemRole,
    String? salaryType,
    double? baseSalary,
    String? payCycle,
    String? payoutUpi,
  }) async {
    final resolvedId = resolveStaffId(staffId);
    final idx = staff.indexWhere((s) => s.id == staffId || s.id == resolvedId);
    if (idx < 0) {
      throw Exception('Staff member not found');
    }
    final old = staff[idx];
    final targetBranchId = (branchId != null && branchId.isNotEmpty) ? branchId : old.branchId;
    final optimistic = StaffMember(
      id: old.id,
      name: name ?? old.name,
      role: role ?? old.role,
      phone: phone ?? old.phone,
      email: email ?? old.email,
      branchId: targetBranchId,
      isActive: old.isActive,
      isClockedIn: old.isClockedIn,
      checkInTime: old.checkInTime,
      servicesCount: old.servicesCount,
      serviceRevenue: old.serviceRevenue,
      commissionRate: commissionRate ?? old.commissionRate,
      rating: old.rating,
      assignedServicesCount: old.assignedServicesCount,
      systemRole: systemRole ?? old.systemRole,
      salaryType: salaryType ?? old.salaryType,
      baseSalary: baseSalary ?? old.baseSalary,
      payCycle: payCycle ?? old.payCycle,
      payoutUpi: payoutUpi ?? old.payoutUpi,
    );
    staff[idx] = optimistic;
    notifyListeners();
    try {
      final updated = await api.updateStaff(old.id, {
        if (name != null) 'name': name,
        if (role != null) 'role': role,
        if (phone != null) 'phone': phone,
        if (email != null) 'email': email,
        if (commissionRate != null) 'commissionRate': commissionRate * 100.0,
        if (branchId != null && branchId.isNotEmpty) 'branchId': branchId,
        if (systemRole != null && systemRole.isNotEmpty) 'systemRole': systemRole,
        if (salaryType != null && salaryType.isNotEmpty) 'salaryType': salaryType,
        if (baseSalary != null) 'baseSalary': baseSalary,
        if (payCycle != null && payCycle.isNotEmpty) 'payCycle': payCycle,
        if (payoutUpi != null) 'payoutUpi': payoutUpi,
      });
      final savedMember = StaffMember.fromJson(updated);
      final curIdx = staff.indexWhere((s) => s.id == staffId || s.id == old.id || s.id == savedMember.id);
      if (curIdx >= 0) staff[curIdx] = savedMember;
      notifyListeners();
      return savedMember;
    } catch (e) {
      final revertIdx = staff.indexWhere((s) => s.id == staffId || s.id == old.id);
      if (revertIdx >= 0) staff[revertIdx] = old;
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteStaff(String staffId) async {
    final resolvedId = resolveStaffId(staffId);
    final idx = staff.indexWhere((s) => s.id == staffId || s.id == resolvedId);
    if (idx < 0) return;
    final removed = staff.removeAt(idx);
    notifyListeners();
    try {
      await api.deleteStaff(removed.id);
    } catch (e) {
      staff.insert(idx.clamp(0, staff.length), removed);
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<StaffMember?> toggleStaffClockIn(
    String id, {
    double? latitude,
    double? longitude,
    double? accuracyMeters,
  }) async {
    final resolvedId = resolveStaffId(id);
    final idx = staff.indexWhere((s) => s.id == id || s.id == resolvedId);
    if (idx < 0) return null;
    final prevClockedIn = staff[idx].isClockedIn;
    staff[idx].isClockedIn = !prevClockedIn;
    notifyListeners();
    try {
      final updated = await api.toggleStaffClock(
        staff[idx].id,
        latitude: latitude,
        longitude: longitude,
        accuracyMeters: accuracyMeters,
      );
      staff[idx] = StaffMember.fromJson(updated);
      notifyListeners();
      return staff[idx];
    } catch (e) {
      staff[idx].isClockedIn = prevClockedIn;
      lastSyncError = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> addService(ServiceItem service) async {
    catalog.add(service);
    notifyListeners();
    try {
      final bId = activeBranch?.id ?? '';
      final created = await api.createService({
        'name': service.name,
        'category': service.category,
        'price': service.price,
        'durationMinutes': service.durationMinutes,
        if (bId.isNotEmpty) 'branchId': bId,
      });
      final idx = catalog.indexOf(service);
      if (idx >= 0) catalog[idx] = ServiceItem.fromJson(created, branchId: bId);
      notifyListeners();
    } catch (e) {
      catalog.remove(service);
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateService(
    ServiceItem service, {
    required String name,
    required double price,
    int? durationMinutes,
    String? category,
  }) async {
    final idx = catalog.indexWhere((s) => s.id == service.id);
    if (idx < 0) return;
    final oldService = catalog[idx];
    final bId = activeBranch?.id ?? '';
    final updatedBranchPrices = Map<String, double>.from(oldService.branchPrices);
    if (bId.isNotEmpty) {
      updatedBranchPrices[bId] = price;
    }

    catalog[idx] = oldService.copyWith(
      name: name,
      price: price,
      basePrice: bId.isEmpty ? price : oldService.basePrice,
      branchPrices: updatedBranchPrices,
      durationMinutes: durationMinutes ?? oldService.durationMinutes,
      category: category ?? oldService.category,
    );
    notifyListeners();

    try {
      final updatedJson = await api.updateService(service.id, {
        'name': name,
        'price': price,
        if (durationMinutes != null) 'durationMinutes': durationMinutes,
        if (category != null) 'category': category,
        if (bId.isNotEmpty) 'branchId': bId,
      });
      final currentIdx = catalog.indexWhere((s) => s.id == service.id);
      if (currentIdx >= 0) {
        catalog[currentIdx] = ServiceItem.fromJson(updatedJson, branchId: bId);
      }
      notifyListeners();
    } catch (e) {
      final revertIdx = catalog.indexWhere((s) => s.id == service.id);
      if (revertIdx >= 0) catalog[revertIdx] = oldService;
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteService(String serviceId) async {
    final idx = catalog.indexWhere((s) => s.id == serviceId);
    if (idx < 0) return;
    final removed = catalog.removeAt(idx);
    notifyListeners();
    try {
      await api.deleteService(serviceId);
    } catch (e) {
      catalog.insert(idx.clamp(0, catalog.length), removed);
      lastSyncError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> addInventoryItem(InventoryItem item) async {
    inventory.insert(0, item);
    notifyListeners();
    try {
      final created = await api.createInventoryItem({
        'name': item.name,
        'category': item.category,
        'currentStock': item.stock,
        'baselineStock': item.baselineStock,
        'minThreshold': item.minAlert,
        'sellingPrice': item.price,
        'retailPrice': item.price,
        'unit': item.unit,
        'brand': item.sizeVolume,
        if (activeBranch?.id != null && activeBranch!.id.isNotEmpty) 'branchId': activeBranch!.id,
      });
      final idx = inventory.indexOf(item);
      if (idx >= 0) inventory[idx] = InventoryItem.fromJson(created);
      notifyListeners();
    } catch (e) {
      inventory.remove(item);
      lastSyncError = e.toString();
      notifyListeners();
    }
  }

  Future<void> addExpense(ExpenseItem item) async {
    final effectiveBranchId = item.branchId.isNotEmpty
        ? item.branchId
        : (activeBranch?.id ?? '');
    final expenseToSave = ExpenseItem(
      id: item.id,
      category: item.category,
      amount: item.amount,
      date: item.date,
      note: item.note,
      branchId: effectiveBranchId,
    );
    expenses.insert(0, expenseToSave);
    recalculateBranchMetrics();
    notifyListeners();
    try {
      final created = await api.createExpense({
        'title': expenseToSave.note.isNotEmpty ? expenseToSave.note : expenseToSave.category,
        'category': expenseToSave.category,
        'amount': expenseToSave.amount,
        'date': DateFormat('yyyy-MM-dd').format(expenseToSave.date),
        'notes': expenseToSave.note,
        if (effectiveBranchId.isNotEmpty) 'branchId': effectiveBranchId,
      });
      final idx = expenses.indexOf(expenseToSave);
      if (idx >= 0) expenses[idx] = ExpenseItem.fromJson(created);
      recalculateBranchMetrics();
      notifyListeners();
    } catch (e) {
      expenses.remove(expenseToSave);
      recalculateBranchMetrics();
      lastSyncError = e.toString();
      notifyListeners();
    }
  }

  void toggleOfferStatus(String id) {
    final idx = offers.indexWhere((o) => o.id == id);
    if (idx >= 0) {
      offers[idx].isActive = !offers[idx].isActive;
      notifyListeners();
    }
  }

  void addOffer(OfferItem offer) {
    offers.add(offer);
    notifyListeners();
  }

  Future<void> checkInCustomer({
    required String customerName,
    required String phone,
    required List<ServiceItem> services,
    required String assignedStaff,
    required String seatId,
    String notes = "",
    String gender = "Female",
    String dateOfBirth = "",
  }) async {
    if (!isPlaceholderCustomerName(customerName) && phoneMatchKey(phone).isNotEmpty) {
      final existingByPhone = findCustomerByPhone(phone);
      if (existingByPhone == null) {
        await ensureCustomerInCrm(
          name: customerName,
          phone: phone,
          gender: gender,
          dateOfBirth: dateOfBirth,
          preferredStaff: assignedStaff,
          tag: 'Walk-In',
        );
      }
    }
    final tempId = "ins_${DateTime.now().millisecondsSinceEpoch}";
    final isWaiting = seatId == "Waiting";
    final now = TimeOfDayHelper.formatNow();
    final matchedStaff = _resolveStaffMember(null, assignedStaff);
    final initialVisitItems = services
        .map((s) => VisitServiceItem(
              service: s,
              staffId: matchedStaff?.id ?? '',
              staffName: matchedStaff?.name ?? assignedStaff,
              status: isWaiting ? "confirmed" : "in_service",
            ))
        .toList();

    final newClient = InSalonClient(
      id: tempId,
      customerName: customerName,
      phone: phone,
      services: List<ServiceItem>.from(services),
      visitServices: initialVisitItems,
      assignedStaff: matchedStaff?.name ?? assignedStaff,
      seatId: seatId,
      checkInTime: now,
      elapsedMinutes: 1,
      status: isWaiting ? "Waiting" : "In Salon",
      notes: notes,
      branchId: activeBranch?.id ?? '',
    );

    inSalonClients.insert(0, newClient);

    if (!isWaiting) {
      final seatIdx = seats.indexWhere((s) => s.id == seatId);
      if (seatIdx >= 0) {
        seats[seatIdx].isInUse = true;
        seats[seatIdx].currentClientId = tempId;
        seats[seatIdx].currentClientName = customerName;
      }
    }

    notifyListeners();

    try {
      final totalServicePrice = services.fold(0.0, (s, item) => s + item.price);
      final created = await api.createAppointment({
        'customerName': customerName,
        'customerPhone': phone,
        if (services.isNotEmpty && services.first.id.isNotEmpty) 'serviceId': services.first.id,
        'serviceName': services.map((s) => s.name).join(' + '),
        if (matchedStaff != null) 'staffId': matchedStaff.id,
        'staffName': matchedStaff?.name ?? assignedStaff,
        'servicesList': initialVisitItems.map((v) => v.toJson()).toList(),
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'startTime': DateFormat('HH:mm').format(DateTime.now()),
        'durationMinutes': services.fold(0, (s, item) => s + item.durationMinutes),
        'price': totalServicePrice,
        'status': isWaiting ? 'confirmed' : 'in_service',
        'notes': notes,
        'source': 'front_desk',
        'allowDoubleBooking': true,
        if (activeBranch?.id != null && activeBranch!.id.isNotEmpty) 'branchId': activeBranch!.id,
      });
      final createdAppt = Appointment.fromJson(created);
      newClient.backendAppointmentId = createdAppt.id;
      appointments.insert(0, createdAppt);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> appendServiceToAppointment(
    String appointmentId,
    ServiceItem service, {
    String? staffId,
    String? staffName,
    bool markPreviousDone = true,
  }) async {
    final resolvedSrv = _resolveCatalogService(service.id, service.name) ?? service;
    final idx = appointments.indexWhere((a) => a.id == appointmentId);
    final appt = idx >= 0 ? appointments[idx] : null;
    final matchedSt = _resolveStaffMember(staffId, staffName ?? appt?.staffName);
    final effStaffId = matchedSt?.id ?? (staffId ?? appt?.staffId ?? '');
    final effStaffName = matchedSt?.name ?? (staffName ?? appt?.staffName ?? '');

    if (appt != null) {
      if (markPreviousDone) {
        for (final vs in appt.visitServices) {
          if (vs.status == 'in_service' || vs.status == 'confirmed' || vs.status == 'waiting') {
            vs.status = 'done';
          }
        }
      }
      appt.visitServices.add(VisitServiceItem(
        service: resolvedSrv,
        staffId: effStaffId,
        staffName: effStaffName,
        status: 'in_service',
      ));
      appt.serviceName = appt.visitServices.map((v) => v.service.name).join(' + ');
      appt.price = appt.visitServices.fold(0.0, (sum, v) => sum + v.service.price);
      appt.durationMinutes = appt.visitServices.fold(0, (sum, v) => sum + v.service.durationMinutes);
      if (appt.status != 'Completed') appt.status = 'In Service';
      notifyListeners();
    }

    try {
      final updated = await api.appendAppointmentService(appointmentId, {
        if (resolvedSrv.id.isNotEmpty) 'serviceId': resolvedSrv.id,
        'name': resolvedSrv.name,
        'price': resolvedSrv.price,
        'durationMinutes': resolvedSrv.durationMinutes,
        if (effStaffId.isNotEmpty) 'staffId': effStaffId,
        if (effStaffName.isNotEmpty) 'staffName': effStaffName,
        'markPreviousDone': markPreviousDone,
        'status': 'in_service',
      });
      final synced = Appointment.fromJson(updated);
      final syncIdx = appointments.indexWhere((a) => a.id == appointmentId);
      if (syncIdx >= 0) {
        appointments[syncIdx] = synced;
      } else {
        appointments.insert(0, synced);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('appendServiceToAppointment remote sync notice: $e');
    }
  }

  Future<void> appendServiceToInSalonVisit(
    InSalonClient client,
    ServiceItem service, {
    String? staffId,
    String? staffName,
    bool markPreviousDone = true,
  }) async {
    final resolvedSrv = _resolveCatalogService(service.id, service.name) ?? service;
    final matchedSt = _resolveStaffMember(staffId, staffName ?? client.assignedStaff);
    final effStaffId = matchedSt?.id ?? (staffId ?? '');
    final effStaffName = matchedSt?.name ?? (staffName ?? client.assignedStaff);

    if (markPreviousDone) {
      for (final vs in client.visitServices) {
        if (vs.status == 'in_service' || vs.status == 'confirmed' || vs.status == 'waiting') {
          vs.status = 'done';
        }
      }
    }
    client.visitServices.add(VisitServiceItem(
      service: resolvedSrv,
      staffId: effStaffId,
      staffName: effStaffName,
      status: 'in_service',
    ));
    client.services.add(resolvedSrv);
    if (client.status != 'Completed') {
      client.status = 'In Salon';
    }
    notifyListeners();

    String? targetApptId = client.backendAppointmentId;
    if ((targetApptId == null || targetApptId.isEmpty) && !client.id.startsWith('ins_')) {
      targetApptId = client.id;
    }
    if (targetApptId == null || targetApptId.isEmpty) {
      final candidate = appointments.where((a) =>
          a.status != 'Completed' &&
          a.status != 'Cancelled' &&
          a.customerName.trim().toLowerCase() == client.customerName.trim().toLowerCase());
      if (candidate.isNotEmpty) {
        targetApptId = candidate.first.id;
        client.backendAppointmentId = targetApptId;
      }
    }
    if (targetApptId != null && targetApptId.isNotEmpty) {
      await appendServiceToAppointment(
        targetApptId,
        resolvedSrv,
        staffId: effStaffId,
        staffName: effStaffName,
        markPreviousDone: markPreviousDone,
      );
    }
  }

  void updateInSalonClient({
    required String clientId,
    String? newSeatId,
    String? newStaff,
    List<ServiceItem>? newServices,
  }) {
    final idx = inSalonClients.indexWhere((c) => c.id == clientId);
    if (idx < 0) return;

    final client = inSalonClients[idx];

    if (newSeatId != null && newSeatId != client.seatId) {
      final oldSeatIdx = seats.indexWhere((s) => s.id == client.seatId);
      if (oldSeatIdx >= 0) {
        seats[oldSeatIdx].isInUse = false;
        seats[oldSeatIdx].currentClientId = null;
        seats[oldSeatIdx].currentClientName = null;
      }
      if (newSeatId != "Waiting") {
        final newSeatIdx = seats.indexWhere((s) => s.id == newSeatId);
        if (newSeatIdx >= 0) {
          seats[newSeatIdx].isInUse = true;
          seats[newSeatIdx].currentClientId = client.id;
          seats[newSeatIdx].currentClientName = client.customerName;
        }
        client.status = "In Salon";
      } else {
        client.status = "Waiting";
      }
      client.seatId = newSeatId;
    }

    if (newStaff != null) client.assignedStaff = newStaff;
    if (newServices != null && newServices.isNotEmpty) client.services = newServices;

    notifyListeners();
  }

  void moveClientToBilling(InSalonClient client) {
    activeBillingClient = client;
    activeBillingAppointmentId = client.backendAppointmentId ?? (!client.id.startsWith('ins_') ? client.id : null);

    final matchedByPhone = findCustomerByPhone(client.phone);
    if (matchedByPhone != null) {
      posSelectedCustomer = matchedByPhone;
    } else if (phoneMatchKey(client.phone).isEmpty) {
      final existingIdx = customers.indexWhere((c) => c.name.toLowerCase() == client.customerName.toLowerCase());
      if (existingIdx >= 0) {
        posSelectedCustomer = customers[existingIdx];
      } else {
        posSelectedCustomer = Customer(
          id: "tmp_${client.id}",
          name: client.customerName,
          phone: client.phone,
          email: "",
          visitsCount: 1,
          totalSpent: 0,
        );
      }
    } else {
      posSelectedCustomer = Customer(
        id: "tmp_${client.id}",
        name: client.customerName,
        phone: client.phone,
        email: "",
        visitsCount: 1,
        totalSpent: 0,
      );
    }

    posCart.clear();
    if (client.visitServices.isNotEmpty) {
      for (final item in client.visitServices) {
        final matchedSt = _resolveStaffMember(
          item.staffId,
          item.staffName.isNotEmpty ? item.staffName : client.assignedStaff,
        );
        posCart.add(CartItem(
          service: item.service,
          quantity: 1,
          staffId: matchedSt?.id ?? (item.staffId.isNotEmpty ? item.staffId : null),
          staffName: matchedSt?.name ?? (item.staffName.isNotEmpty ? item.staffName : client.assignedStaff),
        ));
      }
    } else {
      final matchedSt = _resolveStaffMember(null, client.assignedStaff);
      for (final svc in client.services) {
        posCart.add(CartItem(
          service: svc,
          quantity: 1,
          staffId: matchedSt?.id,
          staffName: matchedSt?.name ?? client.assignedStaff,
        ));
      }
    }

    notifyListeners();
  }

  void startAppointmentBilling(Appointment appt) {
    activeBillingClient = null;
    activeBillingAppointmentId = appt.id;

    Customer? existingCustomer = (appt.customerId.isNotEmpty)
        ? visibleCustomers.cast<Customer?>().firstWhere(
            (c) => c != null && c.id == appt.customerId,
            orElse: () => null,
          )
        : null;
    existingCustomer ??= findCustomerByPhone(appt.customerPhone, pool: visibleCustomers);
    if (existingCustomer == null && phoneMatchKey(appt.customerPhone).isEmpty) {
      for (final c in visibleCustomers) {
        if (c.name.isNotEmpty && c.name.toLowerCase() == appt.customerName.toLowerCase()) {
          existingCustomer = c;
          break;
        }
      }
    }
    final customer = existingCustomer ??
        Customer(
          id: 'cst_${DateTime.now().millisecondsSinceEpoch}',
          name: appt.customerName,
          phone: appt.customerPhone,
          email: '',
          visitsCount: 1,
          totalSpent: appt.price,
          tag: 'Appointment',
        );
    if (existingCustomer == null && !isPlaceholderCustomerName(appt.customerName) && phoneMatchKey(appt.customerPhone).isNotEmpty) {
      addCustomer(customer);
    }
    posSelectedCustomer = customer;

    posCart.clear();
    final itemsToBill = appt.visitServices;
    for (final item in itemsToBill) {
      final resolvedSvc = _resolveCatalogService(item.service.id, item.service.name) ??
          ServiceItem(
            id: item.service.id.isNotEmpty
                ? item.service.id
                : 'srv_appt_${DateTime.now().millisecondsSinceEpoch}_${posCart.length}',
            name: item.service.name,
            price: item.service.price,
            durationMinutes: item.service.durationMinutes > 0 ? item.service.durationMinutes : 45,
            category: item.service.category,
          );
      final matchedSt = _resolveStaffMember(
        item.staffId,
        item.staffName.isNotEmpty ? item.staffName : appt.staffName,
      );
      posCart.add(CartItem(
        service: resolvedSvc,
        quantity: 1,
        staffId: matchedSt?.id ?? (item.staffId.isNotEmpty ? item.staffId : null),
        staffName: matchedSt?.name ?? (item.staffName.isNotEmpty ? item.staffName : appt.staffName),
      ));
    }

    updateAppointmentStatus(appt.id, "In Service");
    notifyListeners();
  }

  Future<Map<String, dynamic>> editInvoice(String invoiceId, Map<String, dynamic> payload) async {
    final res = await api.updateInvoice(invoiceId, payload);
    final updated = res['invoice'] is Map
        ? Map<String, dynamic>.from(res['invoice'] as Map)
        : res;
    if (res['customer'] is Map) {
      _upsertLocalCustomer(
        Customer.fromJson(Map<String, dynamic>.from(res['customer'] as Map)),
        preferCandidateValues: true,
      );
    }
    final idx = invoices.indexWhere((i) => (i['id'] ?? '').toString() == invoiceId);
    if (idx >= 0) {
      invoices[idx] = updated;
    } else {
      invoices.insert(0, updated);
    }
    recalculateBranchMetrics();
    notifyListeners();
    await syncWorkspace().catchError((_) {});
    return updated;
  }

  Future<Map<String, dynamic>> refundInvoice(
    String invoiceId, {
    double? amount,
    String reason = '',
    bool restockInventory = true,
  }) async {
    final res = await api.refundInvoice(
      invoiceId,
      amount: amount,
      reason: reason,
      restockInventory: restockInventory,
    );
    final updated = res['invoice'] is Map
        ? Map<String, dynamic>.from(res['invoice'] as Map)
        : res;
    if (res['customer'] is Map) {
      _upsertLocalCustomer(
        Customer.fromJson(Map<String, dynamic>.from(res['customer'] as Map)),
        preferCandidateValues: true,
      );
    }
    final idx = invoices.indexWhere((i) => (i['id'] ?? '').toString() == invoiceId);
    if (idx >= 0) {
      invoices[idx] = updated;
    }
    recalculateBranchMetrics();
    notifyListeners();
    await syncWorkspace().catchError((_) {});
    return updated;
  }

  Future<void> refreshMembershipAndLoyalty() async {
    final plansRes = await api.fetchMembershipPlans(branchId: activeBranch?.id);
    membershipPlans
      ..clear()
      ..addAll(plansRes.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));
    final memRes = await api.fetchMemberships(status: 'active', branchId: activeBranch?.id);
    activeMemberships
      ..clear()
      ..addAll(memRes.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));
    final cfgRes = await api.fetchLoyaltyConfig();
    loyaltyConfig = cfgRes;
    notifyListeners();
  }

  Future<Map<String, dynamic>> completeStaffCheckout({
    required String method,
    required double amount,
    String? invoiceNumber,
    String? staffName,
    Map<String, double>? splitBreakdown,
    int loyaltyPointsRedeemed = 0,
    bool applyMembershipDiscount = true,
    double tipAmount = 0.0,
    String status = 'paid',
    String? notes,
  }) async {
    return completePayment(
      method: method,
      amount: amount,
      invoiceNumber: invoiceNumber,
      staffName: staffName,
      splitBreakdown: splitBreakdown,
      loyaltyPointsRedeemed: loyaltyPointsRedeemed,
      applyMembershipDiscount: applyMembershipDiscount,
      tipAmount: tipAmount,
      status: status,
      notes: notes,
    );
  }

  Future<void> logout() async {
    await api.clearToken();
    _clearWorkspaceData();
    isAuthenticated = false;
    notifyListeners();
  }
}

class TimeOfDayHelper {
  static String formatNow() {
    final now = DateTime.now();
    final hour12 = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final period = now.hour >= 12 ? "PM" : "AM";
    return "${hour12.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} $period";
  }
}
