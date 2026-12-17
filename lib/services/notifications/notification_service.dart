import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/reminder.dart';

/// Ação escolhida pelo usuário em uma notificação de lembrete.
enum ReminderNotificationAction {
  /// Tocou na notificação: abrir o lembrete.
  open,

  /// Botão "Concluir".
  complete,

  /// Botão "Adiar 10 min".
  snooze,
}

/// Evento de toque/ação em uma notificação de lembrete.
class ReminderNotificationEvent {
  const ReminderNotificationEvent({
    required this.reminderId,
    required this.occurrence,
    required this.action,
  });

  final String reminderId;
  final DateTime? occurrence;
  final ReminderNotificationAction action;
}

/// Centraliza a inicialização e o agendamento de notificações locais para
/// a agenda.
///
/// Observação sobre fuso horário: por simplicidade, o app assume o fuso
/// 'America/Sao_Paulo'. Se o app precisar rodar em outros fusos, troque
/// [_timeZoneName] (idealmente detectando o fuso do dispositivo com um
/// pacote como `flutter_timezone`).
class NotificationService {
  NotificationService() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const String _timeZoneName = 'America/Sao_Paulo';
  static const String _channelId = 'reminders_channel';
  static const String _channelName = 'Lembretes e Agenda';
  static const String _channelDescription =
      'Notificações de lembretes e compromissos da agenda';

  static const String actionComplete = 'complete';
  static const String actionSnooze = 'snooze';

  /// Quantas ocorrências futuras de uma tarefa repetida ficam agendadas no
  /// sistema de uma vez. As seguintes são agendadas conforme o app é
  /// aberto e na sincronização de 1h em 1h.
  static const int maxScheduledPerReminder = 6;

  /// Slot reservado para a notificação de "adiar".
  static const int snoozeSlot = 15;

  bool _initialized = false;

  final _events = StreamController<ReminderNotificationEvent>.broadcast();
  ReminderNotificationEvent? _launchEvent;

  /// Toques/ações em notificações enquanto o app está aberto (ou que o
  /// trouxeram para a frente).
  Stream<ReminderNotificationEvent> get events => _events.stream;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(_timeZoneName));
    } catch (_) {
      // Se o fuso não existir na base de dados embarcada, cai para UTC.
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    final iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          'reminder',
          actions: [
            DarwinNotificationAction.plain(
              actionComplete,
              'Concluir',
              options: {DarwinNotificationActionOption.foreground},
            ),
            DarwinNotificationAction.plain(
              actionSnooze,
              'Adiar 10 min',
              options: {DarwinNotificationActionOption.foreground},
            ),
          ],
        ),
      ],
    );

    await _plugin.initialize(
      InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _onResponse,
    );

    const androidChannel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.max,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(androidChannel);

    // Notificação que abriu o app (app estava fechado).
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && response != null) {
        _launchEvent = _parse(response);
      }
    } catch (_) {}

    _initialized = true;
  }

  /// Devolve (uma única vez) a notificação que abriu o app, se houver.
  Future<ReminderNotificationEvent?> takeLaunchEvent() async {
    await init();
    final event = _launchEvent;
    _launchEvent = null;
    return event;
  }

  void _onResponse(NotificationResponse response) {
    final event = _parse(response);
    if (event != null) _events.add(event);
  }

  ReminderNotificationEvent? _parse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return null;
    try {
      final map = jsonDecode(payload) as Map<String, dynamic>;
      final action = switch (response.actionId) {
        actionComplete => ReminderNotificationAction.complete,
        actionSnooze => ReminderNotificationAction.snooze,
        _ => ReminderNotificationAction.open,
      };
      return ReminderNotificationEvent(
        reminderId: map['id'] as String,
        occurrence: map['at'] == null
            ? null
            : DateTime.tryParse(map['at'] as String),
        action: action,
      );
    } catch (_) {
      // Payload antigo (versões anteriores só guardavam nada).
      return null;
    }
  }

  /// Solicita permissão de notificações ao usuário (Android 13+ e iOS).
  /// Deve ser chamado a partir de uma tela, após o login.
  Future<bool> requestPermission() async {
    await init();

    if (Platform.isIOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }

    if (Platform.isAndroid) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      return granted ?? false;
    }

    return true;
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      actions: [
        // showsUserInterface: abre o app para concluir/adiar com segurança
        // (o banco local só é acessado com o app aberto).
        AndroidNotificationAction(
          actionComplete,
          'Concluir',
          showsUserInterface: true,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          actionSnooze,
          'Adiar 10 min',
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    ),
    iOS: DarwinNotificationDetails(categoryIdentifier: 'reminder'),
  );

  String _bodyFor(Reminder reminder, DateTime occurrence) {
    final hh = occurrence.hour.toString().padLeft(2, '0');
    final mm = occurrence.minute.toString().padLeft(2, '0');
    final prefix = reminder.advanceMinutes > 0 ? 'Às $hh:$mm · ' : '';
    switch (reminder.kind) {
      case ReminderKind.order:
        final count = reminder.items.length;
        return '$prefix$count produto(s) prontos para ir ao carrinho. '
            'Toque para revisar.';
      case ReminderKind.visit:
        final parts = [
          if (reminder.clientName?.isNotEmpty == true) reminder.clientName!,
          if (reminder.address?.isNotEmpty == true) reminder.address!,
        ];
        return '$prefix${parts.isEmpty ? 'Visita agendada' : parts.join(' · ')}';
      case ReminderKind.checklist:
        final pending = reminder.checklist.where((c) => !c.done).length;
        return '$prefix$pending item(ns) para fazer.';
      case ReminderKind.simple:
        break;
    }
    final notes = reminder.notes;
    return '$prefix${notes != null && notes.isNotEmpty ? notes : 'Você tem um lembrete agora.'}';
  }

  String _payload(Reminder reminder, DateTime occurrence) => jsonEncode({
    'id': reminder.id,
    'at': occurrence.toIso8601String(),
  });

  /// Agenda as próximas ocorrências do lembrete (cancelando as antigas).
  Future<void> scheduleReminder(Reminder reminder) async {
    await init();
    await cancelReminder(reminder, keepSnooze: true);
    if (!reminder.notificationEnabled || reminder.done) return;

    final now = DateTime.now();
    final advance = Duration(minutes: reminder.advanceMinutes);
    final occurrences = <DateTime>[];

    if (!reminder.isRecurring) {
      occurrences.add(reminder.dateTime);
    } else {
      var after = now.add(advance).subtract(const Duration(minutes: 1));
      if (reminder.lastCompletedAt != null &&
          reminder.lastCompletedAt!.isAfter(after)) {
        after = reminder.lastCompletedAt!;
      }
      occurrences.addAll(
        reminder.recurrence.occurrencesBetween(
          reminder.dateTime,
          after.add(const Duration(minutes: 1)),
          now.add(const Duration(days: 400)),
          limit: maxScheduledPerReminder,
        ),
      );
    }

    var slot = 0;
    for (final occurrence in occurrences) {
      final fireAt = occurrence.subtract(advance);
      if (!fireAt.isAfter(now)) continue;
      await _schedule(
        id: reminder.notificationIdBase + slot,
        title: reminder.title,
        body: _bodyFor(reminder, occurrence),
        fireAt: fireAt,
        payload: _payload(reminder, occurrence),
      );
      slot++;
      if (slot >= maxScheduledPerReminder) break;
    }
  }

  /// Agenda um novo aviso daqui a [delay] (botão "Adiar").
  Future<void> snooze(
    Reminder reminder,
    DateTime? occurrence, {
    Duration delay = const Duration(minutes: 10),
  }) async {
    await init();
    final fireAt = DateTime.now().add(delay);
    await _schedule(
      id: reminder.notificationIdBase + snoozeSlot,
      title: reminder.title,
      body: _bodyFor(reminder, occurrence ?? fireAt),
      fireAt: fireAt,
      payload: _payload(reminder, occurrence ?? fireAt),
    );
  }

  // -------------------------------------------------------------------------
  // Agendamento: alarme EXATO quando permitido
  // -------------------------------------------------------------------------

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// No Android 12+ alarmes exatos dependem da permissão "Alarmes e
  /// lembretes". Sem ela, o Android (e principalmente fabricantes como
  /// Motorola/Xiaomi/Samsung, que economizam bateria) pode atrasar muito
  /// ou até descartar os avisos com o app fechado.
  Future<bool> canScheduleExact() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required DateTime fireAt,
    required String payload,
  }) async {
    final exact = await canScheduleExact();
    Future<void> run(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(fireAt, tz.local),
      _details,
      payload: payload,
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    try {
      await run(
        exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Permissão de alarme exato revogada no meio do caminho: usa o modo
      // inexato para pelo menos não perder o aviso.
      if (!exact) rethrow;
      await run(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  // -------------------------------------------------------------------------
  // Diagnóstico (tela "Notificações")
  // -------------------------------------------------------------------------

  /// Notificações do app estão liberadas no sistema?
  Future<bool> areNotificationsEnabled() async {
    await init();
    if (!Platform.isAndroid) return true;
    try {
      return await _android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Abre a tela do sistema para liberar "Alarmes e lembretes".
  Future<bool> requestExactAlarmPermission() async {
    await init();
    if (!Platform.isAndroid) return true;
    try {
      return await _android?.requestExactAlarmsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Quantos avisos estão agendados no sistema agora.
  Future<int> pendingCount() async {
    await init();
    try {
      final list = await _plugin.pendingNotificationRequests();
      return list.length;
    } catch (_) {
      return -1;
    }
  }

  static const int _testId = 999001;

  /// Mostra uma notificação imediatamente (testa permissão e canal).
  Future<void> showTestNow() async {
    await init();
    await _plugin.show(
      _testId,
      'Teste de notificação',
      'Se você está vendo isto, as notificações do app funcionam. ✅',
      _details,
    );
  }

  /// Agenda uma notificação de teste (testa o agendamento com o app
  /// fechado / tela bloqueada).
  Future<void> scheduleTest(Duration delay) async {
    await init();
    await _schedule(
      id: _testId + 1,
      title: 'Teste de lembrete agendado',
      body: 'Agendado há ${delay.inMinutes} min — o agendamento funciona. ✅',
      fireAt: DateTime.now().add(delay),
      payload: '',
    );
  }

  /// Cancela todas as notificações agendadas de um lembrete.
  Future<void> cancelReminder(Reminder reminder, {bool keepSnooze = false}) async {
    await init();
    await _plugin.cancel(reminder.legacyNotificationId);
    for (var i = 0; i < 16; i++) {
      if (keepSnooze && i == snoozeSlot) continue;
      await _plugin.cancel(reminder.notificationIdBase + i);
    }
  }

  Future<void> cancel(int notificationId) async {
    await init();
    await _plugin.cancel(notificationId);
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
