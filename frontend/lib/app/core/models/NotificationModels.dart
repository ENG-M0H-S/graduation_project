// نموذج بيانات إشعار الموسم
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class SeasonAlert {
  final int id;
  final String title;
  final String message;
  final DateTime createdAt;
  bool isRead;
  final int? seasonId;

  SeasonAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.isRead,
    this.seasonId,
  });

  factory SeasonAlert.fromJson(Map<String, dynamic> json) {
    return SeasonAlert(
      id: json['id'] ?? 0,
      title: json['notification']?['title'] ?? 'بدون عنوان',
      message: json['notification']?['message'] ?? 'بدون محتوى',
      createdAt: DateTime.parse(json['created_at']),
      isRead: json['is_read'] ?? false,
      seasonId: json['season'] is int ? json['season'] : json['season']?['id'],
    );
  }

  FarmNotification toFarmNotification() {
    return FarmNotification(
      id: 'season_$id',
      title: title,
      body: message,
      category: NotificationCategory.season,
      relatedId: seasonId?.toString() ?? '0',
      createdAt: createdAt,
      isRead: isRead,
    );
  }
}

class TransactionAlert {
  final int id;
  final String title;
  final String message;
  final DateTime createdAt;
  bool isRead;
  final int? transactionId;

  TransactionAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.isRead,
    this.transactionId,
  });

  factory TransactionAlert.fromJson(Map<String, dynamic> json) {
    return TransactionAlert(
      id: json['id'] ?? 0,
      title: json['notification']?['title'] ?? 'بدون عنوان',
      message: json['notification']?['message'] ?? 'بدون محتوى',
      createdAt: DateTime.parse(json['created_at']),
      isRead: json['is_read'] ?? false,
      transactionId: json['transaction'] is int ? json['transaction'] : json['transaction']?['id'],
    );
  }

  FarmNotification toFarmNotification() {
    return FarmNotification(
      id: 'transaction_$id',
      title: title,
      body: message,
      category: NotificationCategory.transaction,
      relatedId: transactionId?.toString() ?? '0',
      createdAt: createdAt,
      isRead: isRead,
    );
  }
}

class CropAlert {
  final int id;
  final String title;
  final String message;
  final DateTime createdAt;
  bool isRead;
  final int? cropId;

  CropAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.isRead,
    this.cropId,
  });

  factory CropAlert.fromJson(Map<String, dynamic> json) {
    return CropAlert(
      id: json['id'] ?? 0,
      title: json['notification']?['title'] ?? 'بدون عنوان',
      message: json['notification']?['message'] ?? 'بدون محتوى',
      createdAt: DateTime.parse(json['created_at']),
      isRead: json['is_read'] ?? false,
      cropId: json['crop'] is int ? json['crop'] : json['crop']?['id'],
    );
  }

  FarmNotification toFarmNotification() {
    return FarmNotification(
      id: 'crop_$id',
      title: title,
      body: message,
      category: NotificationCategory.crop,
      relatedId: cropId?.toString() ?? '0',
      createdAt: createdAt,
      isRead: isRead,
    );
  }
}

// نوع الإشعار
enum NotificationCategory {
  season,
  transaction,
  crop,
  other,
}

class FarmNotification {
  final String id;
  final String title;
  final String body;
  final NotificationCategory category;
  final String relatedId;
  final DateTime createdAt;
  bool isRead;
  final Map<String, dynamic>? additionalData;

  FarmNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.relatedId,
    required this.createdAt,
    this.isRead = false,
    this.additionalData,
  });

  // دالة مساعدة للحصول على أيقونة مناسبة لكل فئة
  IconData get icon {
    switch (category) {
      case NotificationCategory.season:
        return Icons.calendar_today;
      case NotificationCategory.transaction:
        return Icons.receipt;
      case NotificationCategory.crop:
        return Icons.eco;
      case NotificationCategory.other:
        return Icons.notifications;
    }
  }

  // دالة مساعدة للحصول على لون مناسب لكل فئة
  Color get color {
    switch (category) {
      case NotificationCategory.season:
        return Colors.blue;
      case NotificationCategory.transaction:
        return Colors.green;
      case NotificationCategory.crop:
        return Colors.orange;
      case NotificationCategory.other:
        return Colors.grey;
    }
  }

  // دالة مساعدة للحصول على نص وصفي للفئة
  String get categoryName {
    switch (category) {
      case NotificationCategory.season:
        return 'إشعارات الموسم';
      case NotificationCategory.transaction:
        return 'إشعارات المعاملات';
      case NotificationCategory.crop:
        return 'إشعار المحاصيل';
      case NotificationCategory.other:
        return 'عام';
    }
  }

  // دالة لتحويل النموذج إلى Map (مفيدة عند الحاجة لإرسال البيانات)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'category': category.toString(),
      'relatedId': relatedId,
      'createdAt': createdAt.toIso8601String(),
      'isRead': isRead,
      'additionalData': additionalData,
    };
  }

  // دالة لإنشاء نموذج من Map (مفيدة عند استقبال البيانات)
  factory FarmNotification.fromMap(Map<String, dynamic> map) {
    return FarmNotification(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      category: _parseCategory(map['category']),
      relatedId: map['relatedId'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
      isRead: map['isRead'] ?? false,
      additionalData: map['additionalData'] as Map<String, dynamic>?,
    );
  }

  // دالة مساعدة لتحويل النص إلى NotificationCategory
  static NotificationCategory _parseCategory(String category) {
    switch (category) {
      case 'NotificationCategory.season':
        return NotificationCategory.season;
      case 'NotificationCategory.transaction':
        return NotificationCategory.transaction;
      case 'NotificationCategory.crop':
        return NotificationCategory.crop;
      default:
        return NotificationCategory.other;
    }
  }
}