import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/reminder.dart';

/// Centraliza a inicialização e o agendamento de notificações locais para
/// os lembretes da agenda.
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

  bool _initialized = false;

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
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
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

    _initialized = true;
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

  Future<void> scheduleReminder(Reminder reminder) async {
    await init();

    final scheduledDate = tz.TZDateTime.from(reminder.dateTime, tz.local);

    await _plugin.zonedSchedule(
      reminder.notificationId,
      reminder.title,
      reminder.notes?.isNotEmpty == true
          ? reminder.notes
          : 'Você tem um lembrete agora.',
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      // Inexact para não depender da permissão especial de "alarmes e
      // recordatórios exatos" do Android 12+. Se for essencial disparar no
      // segundo exato, troque para AndroidScheduleMode.exactAllowWhileIdle
      // e solicite a permissão SCHEDULE_EXACT_ALARM.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      // Exigido pela versão do flutter_local_notifications usada aqui:
      // garante que o horário agendado seja tratado como horário absoluto
      // (e não "horário relativo ao fuso do usuário no momento do disparo").
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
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
