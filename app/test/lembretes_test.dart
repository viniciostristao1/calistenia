import 'package:calistenia/services/lembretes_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LembretesConfig', () {
    test('horário padrão é 07:00 quando o dia não tem horário salvo', () {
      const c = LembretesConfig.vazio;
      expect(c.horarioDe(0), LembretesConfig.horarioPadrao);
      expect(c.horaDe(0), 7);
      expect(c.minutoDe(0), 0);
    });

    test('comHorario define minutos do dia e comAtivo alterna a chave', () {
      final c = LembretesConfig.vazio
          .comAtivo(true)
          .comHorario(5, 9 * 60 + 30); // sábado 09:30
      expect(c.ativo, true);
      expect(c.horaDe(5), 9);
      expect(c.minutoDe(5), 30);
      // Dias não configurados seguem no padrão.
      expect(c.horarioDe(0), LembretesConfig.horarioPadrao);
    });

    test('comHorario faz clamp em 0..1439', () {
      final c = LembretesConfig.vazio.comHorario(0, 5000);
      expect(c.horarioDe(0), 1439);
      final c2 = LembretesConfig.vazio.comHorario(0, -10);
      expect(c2.horarioDe(0), 0);
    });

    test('JSON round-trip preserva ativo e horários', () {
      final c = LembretesConfig.vazio
          .comAtivo(true)
          .comHorario(0, 6 * 60 + 30)
          .comHorario(3, 18 * 60);
      final voltou = LembretesConfig.fromJson(c.toJson());
      expect(voltou.ativo, true);
      expect(voltou.horaDe(0), 6);
      expect(voltou.minutoDe(0), 30);
      expect(voltou.horaDe(3), 18);
      expect(voltou.minutoDe(3), 0);
    });

    test('fromJson tolera ausência de campos', () {
      final c = LembretesConfig.fromJson(const {});
      expect(c.ativo, false);
      expect(c.horarioDe(2), LembretesConfig.horarioPadrao);
    });

    test('dia sem lembrete: guarda o horário, volta ao religar e sobrevive ao JSON', () {
      var c = LembretesConfig.vazio.comAtivo(true).comHorario(6, 17 * 60);
      expect(c.temLembrete(6), true);
      c = c.comDia(6, false);
      expect(c.temLembrete(6), false);
      expect(c.horaDe(6), 17); // horário guardado
      final voltou = LembretesConfig.fromJson(c.toJson());
      expect(voltou.temLembrete(6), false);
      expect(voltou.temLembrete(0), true);
      expect(c.comDia(6, true).temLembrete(6), true);
      // escolher um horário religa o dia
      expect(c.comHorario(6, 8 * 60).temLembrete(6), true);
      // comAtivo não perde os dias desligados
      expect(c.comAtivo(false).temLembrete(6), false);
      // config antiga (sem o campo) = todos os dias ligados
      expect(LembretesConfig.fromJson(const {'ativo': true}).sem, isEmpty);
    });
  });
}
