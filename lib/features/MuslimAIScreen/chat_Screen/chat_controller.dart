import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:quranity/core/network/dio_client.dart';
import 'package:quranity/core/network/api_constants.dart';
import 'package:quranity/core/network/app_exceptions.dart';
import 'package:quranity/core/services/auth_service/auth_service.dart';
import 'package:quranity/core/services/storage_service.dart';
import 'chat_disclaimer_dialog.dart';
import 'package:quranity/app/routes/app_routes.dart';
import 'package:quranity/core/config/app_config.dart';
import 'package:quranity/features/settings/account/subscription_screen/subscription_controller.dart';
import 'chat_subscriptions/chat_subscriptions.dart';
import 'package:quranity/app/theme/app_colors.dart';

class ChatController extends GetxController {
  // Text editing controller
  final TextEditingController messageController = TextEditingController();

  // Focus node for text field
  final FocusNode messageFocusNode = FocusNode();

  // Scroll controller for chat list
  final ScrollController scrollController = ScrollController();

  // DioClient for API calls
  final DioClient _dioClient = DioClient();

  // Loading state
  RxBool isLoading = false.obs;
  RxBool isSending = false.obs;

  // User plan and message limits
  RxBool isPremiumUser = false.obs;
  RxInt messagesLeft = 3.obs; // Will be updated from subscription plan
  RxInt freeMessageLimit = 3.obs; // Dynamic limit from subscription plan
  RxString userPlan = 'free'.obs; // Track user plan from backend
  RxBool isLimitReached = false.obs; // Track if limit is reached
  RxBool isLoadingLimits = false.obs; // No need to load, start with default

  // Perspective (set from arguments)
  String perspective = 'general';

  // User profile
  RxString userAvatarUrl = ''.obs;
  RxString userName = ''.obs;

  // Chat messages — start empty
  RxList<ChatMessage> messages = <ChatMessage>[].obs;

  @override
  void onInit() {
    super.onInit();
    // Get perspective from route arguments
    final args = Get.arguments;
    if (args != null && args is Map) {
      perspective = args['perspective'] ?? 'general';
    }

    // Load persisted chat history for this perspective
    _loadChatHistory();

    // Auto-save chat history whenever messages list changes
    ever(messages, (_) {
      _saveChatHistory();
    });

    // Fetch user profile
    _loadUserProfile();
    
    // Load subscription plan and daily chat count
    _loadSubscriptionPlan();
    
    // Check if disclaimer was seen and show if needed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkDisclaimer();
      _scrollToBottom();
    });

    // Listen to subscription status
    if (Get.isRegistered<SubscriptionController>()) {
      final subCtrl = Get.find<SubscriptionController>();
      isPremiumUser.value = subCtrl.hasActiveSubscription.value;
      
      // Update limit when subscription changes
      ever(subCtrl.hasActiveSubscription, (bool isActive) {
        isPremiumUser.value = isActive;
        if (isActive) {
          isLimitReached.value = false; // Reset limit for premium users
        }
        _loadSubscriptionPlan(); // Reload plan limits
      });
    }
  }

  // ============================================================================
  // LOAD SUBSCRIPTION PLAN
  // ============================================================================

  Future<void> _loadSubscriptionPlan() async {
    try {
      if (Get.isRegistered<SubscriptionController>()) {
        final subCtrl = Get.find<SubscriptionController>();
        
        // Get daily limit from subscription plan
        freeMessageLimit.value = subCtrl.aiChatbotDailyLimit;
        isPremiumUser.value = subCtrl.hasUnlimitedAiChatbot;
        
        debugPrint('✅ [CHAT] Subscription plan loaded: limit=${freeMessageLimit.value}, unlimited=${isPremiumUser.value}');
        
        // Load daily count from storage
        await _loadDailyChatCount();
      } else {
        // Fallback if subscription controller not registered
        freeMessageLimit.value = 3;
        await _loadDailyChatCount();
      }
    } catch (e) {
      debugPrint('⚠️ [CHAT] Failed to load subscription plan: $e');
      freeMessageLimit.value = 3;
      await _loadDailyChatCount();
    }
  }

  // ============================================================================
  // LOAD DAILY CHAT COUNT
  // ============================================================================

  Future<void> _loadDailyChatCount() async {
    try {
      if (!AppConfig.kSubscriptionEnabled) return;
      if (isPremiumUser.value) return;

      final res = await _dioClient.post(
        ApiConstants.subscriptionCheckAccess,
        body: {'feature': 'ai_chatbot_question', 'consume': false},
      );

      final allowed = res['allowed'] == true;
      final remaining = res['remaining'] as int? ?? 0;
      
      messagesLeft.value = remaining;
      isLimitReached.value = !allowed;
      
      debugPrint('✅ [CHAT] Loaded daily count from backend API: $remaining/${freeMessageLimit.value}');
    } catch (e) {
      debugPrint('⚠️ [CHAT] Failed to load daily count from backend: $e');
    }
  }




  // ============================================================================
  // LOAD USER PROFILE
  // ============================================================================

  Future<void> _loadUserProfile() async {
    try {
      // Try from AuthService first (cached)
      final authService = Get.find<AuthService>();
      if (authService.currentUser.value != null) {
        userAvatarUrl.value = authService.currentUser.value?.profilePicture ?? '';
        userName.value = authService.currentUser.value?.fullName ?? '';
      }

      // Fetch fresh from API
      final res = await _dioClient.get(ApiConstants.profile);
      if (res['profile_picture'] != null) {
        userAvatarUrl.value = res['profile_picture'].toString();
      }
      if (res['full_name'] != null) {
        userName.value = res['full_name'].toString();
      }
    } on UnauthorizedException {
      // Token expired — silently skip, cached data is enough
    } on NetworkException {
      // No internet — cached data will show
    } catch (e) {
      // Silently fail — use cached/empty
    }
  }

  // ============================================================================
  // GET PLAN TEXT
  // ============================================================================

  String get planText {
    if (!AppConfig.kSubscriptionEnabled) return 'free_plan'.tr;
    return isPremiumUser.value ? 'premium_plan'.tr : 'free_plan'.tr;
  }

  String get planBadgeText {
    if (isPremiumUser.value) {
      return 'unlimited'.tr;
    } else {
      if (isLimitReached.value) {
        return 'limit_reached'.tr;
      }
      return '${messagesLeft.value}/${freeMessageLimit.value} ${'left'.tr}';
    }
  }

  // ============================================================================
  // CHECK DISCLAIMER
  // ============================================================================

  Future<void> _checkDisclaimer() async {
    final storage = Get.find<StorageService>();
    final alreadySeen = await storage.isChatDisclaimerSeenAsync();
    if (!alreadySeen) {
      Get.dialog(
        ChatDisclaimerDialog(
          onPressed: () {
            storage.setChatDisclaimerSeen(true);
            Get.back();
          },
        ),
        barrierDismissible: false,
      );
    }
  }

  // ============================================================================
  // SEND MESSAGE
  // ============================================================================

  void sendMessage() {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    // Check if user has messages left (only for free users, only when enabled)
    if (AppConfig.kSubscriptionEnabled &&
        !isPremiumUser.value &&
        (messagesLeft.value <= 0 || isLimitReached.value)) {
      _showChatLimitPaywall();
      return;
    }

    // Add user message with "sending" status
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      isUser: true,
      isSent: false,
      isDelivered: false,
      timestamp: DateTime.now(),
    );

    messages.add(userMessage);
    messageController.clear();
    _scrollToBottom();

    // Show single check after 500ms (sent)
    Future.delayed(const Duration(milliseconds: 500), () {
      final index = messages.indexWhere((msg) => msg.id == userMessage.id);
      if (index != -1) {
        messages[index] = messages[index].copyWith(isSent: true);
        messages.refresh();
      }
    });

    // Show double check after 1.5 seconds (delivered)
    Future.delayed(const Duration(milliseconds: 1500), () {
      final index = messages.indexWhere((msg) => msg.id == userMessage.id);
      if (index != -1) {
        messages[index] = messages[index].copyWith(isSent: true, isDelivered: true);
        messages.refresh();
      }
    });

    // Call real API
    _callChatbotApi(text);
  }

  // ============================================================================
  // CALL CHATBOT API
  // ============================================================================

  Future<void> _callChatbotApi(String question) async {
    isSending.value = true;
    try {
      final res = await _dioClient.post(
        ApiConstants.chatbot,
        body: {
          'question': question,
          'perspective': perspective,
        },
      );

      // Extract answer
      final answer = res['answer']?.toString() ?? '';

      // Sync remaining count from backend (if provided)
      if (res['remaining'] != null) {
        messagesLeft.value = res['remaining'] as int;
        debugPrint('✅ [CHAT] Messages remaining synced from chatbot backend: ${messagesLeft.value}');
      } else if (!isPremiumUser.value) {
        // Fallback: Call check-access API to consume and get updated remaining count
        try {
          final limitRes = await _dioClient.post(
            ApiConstants.subscriptionCheckAccess,
            body: {'feature': 'ai_chatbot_question', 'consume': true},
          );
          
          final allowed = limitRes['allowed'] == true;
          final remaining = limitRes['remaining'] as int? ?? 0;
          
          messagesLeft.value = remaining;
          isLimitReached.value = !allowed;
          debugPrint('✅ [CHAT] Messages remaining synced from check-access API: ${messagesLeft.value}');
        } catch (e) {
          debugPrint('⚠️ [CHAT] Failed to consume limit via check-access API: $e');
          messagesLeft.value = (messagesLeft.value - 1).clamp(0, freeMessageLimit.value);
        }
      }

      // Sync plan info (if provided)
      if (res['plan'] != null) {
        userPlan.value = res['plan'].toString();
        if (Get.isRegistered<SubscriptionController>() &&
            Get.find<SubscriptionController>().hasActiveSubscription.value) {
          isPremiumUser.value = true;
        } else {
          isPremiumUser.value = userPlan.value != 'free';
        }
      }

      // Check if limit reached
      isLimitReached.value = messagesLeft.value <= 0 && !isPremiumUser.value;

      final aiMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: answer.isNotEmpty ? answer : 'chat_empty_response'.tr,
        isUser: false,
        timestamp: DateTime.now(),
      );
      messages.add(aiMessage);

    } on ForbiddenException catch (e) {
      // Backend says limit reached — sync remaining count from exception
      if (e.remaining != null) {
        messagesLeft.value = e.remaining!;
        debugPrint('⚠️ [CHAT] Daily limit reached. Remaining from backend: ${messagesLeft.value}');
      } else {
        messagesLeft.value = 0;
        debugPrint('⚠️ [CHAT] Daily limit reached. Set remaining to 0');
      }

      if (isPremiumUser.value) {
        isLimitReached.value = false;
        Get.snackbar(
          'info'.tr,
          'Subscription sync in progress on the server. Please try again in a moment or restore purchase.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFF2C1E00),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      } else {
        isLimitReached.value = AppConfig.kSubscriptionEnabled;

        // Remove the last user message since it wasn't processed
        if (messages.isNotEmpty && messages.last.isUser) {
          messages.removeLast();
        }

        if (AppConfig.kSubscriptionEnabled) {
          _showChatLimitPaywall();
        }
      }
      
    } on NetworkException {
      _addErrorMessage('chat_error_network'.tr);
    } on UnauthorizedException {
      _addErrorMessage('chat_error_auth'.tr);
      // Navigate to login after short delay
      Future.delayed(const Duration(seconds: 2), () => Get.offAllNamed('/login'));
    } on TimeoutException {
      _addErrorMessage('chat_error_timeout'.tr);
    } on ServerException {
      _addErrorMessage('chat_error_server'.tr);
    } on AppException catch (e) {
      _addErrorMessage(e.message);
    } catch (e) {
      _addErrorMessage('chat_error_general'.tr);
    } finally {
      isSending.value = false;
      _scrollToBottom();
    }
  }


  void _addErrorMessage(String text) {
    messages.add(ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      isUser: false,
      timestamp: DateTime.now(),
      isError: true,
    ));
  }

  // ============================================================================
  // SHOW DAILY LIMIT DIALOG
  // ============================================================================

  void _showChatLimitPaywall() {
    showChatLimitDialog(
      freeLimit: freeMessageLimit.value,
      onUpgrade: () {
        Get.toNamed(AppRoutes.subscriptionScreen)?.then((_) async {
          try {
            if (Get.isRegistered<SubscriptionController>()) {
              final subCtrl = Get.find<SubscriptionController>();
              await subCtrl.fetchSubscriptionStatus();
              if (subCtrl.hasActiveSubscription.value) {
                isPremiumUser.value = true;
                isLimitReached.value = false;
                await _loadSubscriptionPlan();
                Get.snackbar(
                  'upgrade_success'.tr, 'premium_user_message'.tr,
                  snackPosition:   SnackPosition.TOP,
                  duration:        const Duration(seconds: 3),
                  backgroundColor: AppColors.primaryGold.withValues(alpha: 0.9),
                  colorText:       Colors.black,
                  margin:          const EdgeInsets.all(16),
                  icon: const Icon(Icons.check_circle, color: Colors.black),
                );
              }
            }
          } catch (e) {
            debugPrint('❌ [CHAT] Subscription check error: $e');
          }
        });
      },
    );
  }

  void _upgradeToPremium() {
    Get.toNamed(AppRoutes.subscriptionScreen);
  }

  // ============================================================================
  // COPY MESSAGE
  // ============================================================================

  void copyMessage(String text) {
    Clipboard.setData(ClipboardData(text: text));
    Get.snackbar('copied'.tr, 'message_copied'.tr,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 1),
        backgroundColor: const Color(0xFF2A2A2A),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16));
  }

  // ============================================================================
  // PERSIST CHAT HISTORY
  // ============================================================================

  Future<String> _chatHistoryKey() async {
    final storage = Get.find<StorageService>();
    final userId = await storage.getUserId();
    return 'chat_history_${userId ?? 'anonymous'}_$perspective';
  }

  Future<void> _saveChatHistory() async {
    try {
      final key = await _chatHistoryKey();
      final storage = Get.find<StorageService>();
      final jsonStr = jsonEncode(messages.map((m) => m.toJson()).toList());
      await storage.saveChatHistory(key, jsonStr);
      debugPrint('💾 [CHAT] Saved ${messages.length} messages to local storage for key: $key');
    } catch (e) {
      debugPrint('⚠️ [CHAT] Failed to save chat history: $e');
    }
  }

  Future<void> _loadChatHistory() async {
    try {
      final key = await _chatHistoryKey();
      final storage = Get.find<StorageService>();
      final jsonStr = storage.getChatHistory(key);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        final List<ChatMessage> loaded = decoded
            .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>))
            .toList();
        messages.assignAll(loaded);
        debugPrint('💾 [CHAT] Loaded ${messages.length} messages from local storage');
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint('⚠️ [CHAT] Failed to load chat history: $e');
    }
  }

  // ============================================================================
  // SCROLL TO BOTTOM
  // ============================================================================

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
}

// ============================================================================
// CHAT MESSAGE MODEL
// ============================================================================

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isLiked;
  final bool isDisliked;
  final bool isSent;
  final bool isDelivered;
  final bool isError;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isLiked = false,
    this.isDisliked = false,
    this.isSent = false,
    this.isDelivered = false,
    this.isError = false,
  });

  ChatMessage copyWith({
    String? id,
    String? text,
    bool? isUser,
    DateTime? timestamp,
    bool? isLiked,
    bool? isDisliked,
    bool? isSent,
    bool? isDelivered,
    bool? isError,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      isUser: isUser ?? this.isUser,
      timestamp: timestamp ?? this.timestamp,
      isLiked: isLiked ?? this.isLiked,
      isDisliked: isDisliked ?? this.isDisliked,
      isSent: isSent ?? this.isSent,
      isDelivered: isDelivered ?? this.isDelivered,
      isError: isError ?? this.isError,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'isUser': isUser,
        'timestamp': timestamp.toIso8601String(),
        'isLiked': isLiked,
        'isDisliked': isDisliked,
        'isSent': isSent,
        'isDelivered': isDelivered,
        'isError': isError,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      isUser: json['isUser'] as bool? ?? true,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      isLiked: json['isLiked'] as bool? ?? false,
      isDisliked: json['isDisliked'] as bool? ?? false,
      isSent: json['isSent'] as bool? ?? false,
      isDelivered: json['isDelivered'] as bool? ?? false,
      isError: json['isError'] as bool? ?? false,
    );
  }
}

