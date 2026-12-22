import '../services/idioma_repository.dart';

class Strings {
  final Idioma _idioma;
  const Strings(this._idioma);

  static Strings of(Idioma idioma) => Strings(idioma);

  String _t(String pt, String en, String es) => switch (_idioma) {
    Idioma.en => en,
    Idioma.es => es,
    Idioma.pt => pt,
  };

  // Config
  String get configTitulo => _t('Configurações', 'Settings', 'Configuración');
  String get grupoAparencia =>
      _t('Aparência', 'Appearance', 'Apariencia');
  String get grupoTreino => _t('Treino', 'Training', 'Entreno');
  String get grupoDados => _t('Dados', 'Data', 'Datos');
  String get tema => _t('Tema', 'Theme', 'Tema');
  String get temaDesc => _t(
    'Cores e visual do app.',
    'App colors and look.',
    'Colores y aspecto.',
  );
  String get idiomaLabel => _t('Idioma', 'Language', 'Idioma');
  String get idiomaDesc => _t(
    'Escolha o idioma do app.',
    'Choose the app language.',
    'Elige el idioma de la app.',
  );
  String get som => _t('Som', 'Sound', 'Sonido');
  String get somDesc => _t(
    'Bips no fim do treino.',
    'Beeps at workout end.',
    'Pitidos al final del entreno.',
  );
  String get gamificacao => _t('Gamificação', 'Gamification', 'Gamificación');
  String get gamificacaoDesc => _t(
    'Medalhas, troféus e pergunta final.',
    'Medals, trophies and final prompt.',
    'Medallas, trofeos y pregunta final.',
  );
  String get lembrarTreinar =>
      _t('Lembrar de treinar', 'Training reminders', 'Recordatorios');
  String get lembrarDescOn => _t(
    'Aviso nos dias com treino.',
    'Reminder on training days.',
    'Aviso en días con entreno.',
  );
  String get lembrarDescOff => _t('Desligado.', 'Off.', 'Desactivado.');
  String get nenhumTreinoAgendado => _t(
    'Sem dias com treino. Marque os dias no editor.',
    'No training days. Set days in the editor.',
    'Sin días de entreno. Marca los días en el editor.',
  );
  String get gerenciarHorarios =>
      _t('Gerenciar horários', 'Manage schedules', 'Gestionar horarios');
  String get semLembrete =>
      _t('Sem lembrete', 'No reminder', 'Sin recordatorio');
  String get ocultarHorarios =>
      _t('Ocultar horários', 'Hide schedules', 'Ocultar horarios');
  String diasCount(int n) => _t(
    '$n ${n == 1 ? 'dia' : 'dias'}',
    '$n ${n == 1 ? 'day' : 'days'}',
    '$n ${n == 1 ? 'día' : 'días'}',
  );
  String get conta => _t('Conta', 'Account', 'Cuenta');
  String get contaDesc => _t(
    'Salve tudo na conta e recupere depois.',
    'Save everything to your account.',
    'Guarda todo en tu cuenta.',
  );
  String get entrarGoogle => _t(
    'Entrar com Google',
    'Sign in with Google',
    'Iniciar sesión con Google',
  );
  String get sair => _t('Sair', 'Sign out', 'Cerrar sesión');
  String get conectado => _t('Conectado', 'Connected', 'Conectado');
  String get backupArquivo =>
      _t('Backup em arquivo', 'File backup', 'Copia en archivo');
  String get backupDesc => _t(
    'Segunda via em arquivo .json.',
    'Second copy as a .json file.',
    'Segunda copia en .json.',
  );
  String get exportar => _t('Exportar', 'Export', 'Exportar');
  String get importar => _t('Importar', 'Import', 'Importar');
  String get resumoClaudeTitulo =>
      _t('Resumo para a Muse', 'Muse summary', 'Resumen para Muse');
  String get resumoClaudeDesc => _t(
    'Copie o treino ou gere o arquivo de 15 dias.',
    'Copy the workout or make the 15-day file.',
    'Copia el entreno o genera el archivo.',
  );
  String get copiarTreinoHoje => _t(
    'Copiar treino de hoje',
    'Copy today’s workout',
    'Copiar entreno de hoy',
  );
  String get gerarArquivo15dias => _t(
    'Gerar arquivo de 15 dias',
    'Generate 15-day file',
    'Generar archivo de 15 días',
  );
  String get resumoCopiado =>
      _t('Copiado!', 'Copied!', '¡Copiado!');
  String get resumoArquivoTexto => _t(
    'Resumo de treinos para a Muse (Calis Timer).',
    'Workout summary for Muse (Calis Timer).',
    'Resumen de entrenos para Muse (Calis Timer).',
  );

  // Home / Root
  String get treinos => _t('Treinos', 'Workouts', 'Entrenos');
  String get novoTreino => _t('Novo treino', 'New workout', 'Nuevo entreno');
  /// "Novo treino na segunda" / "no sábado" ([d]: 0 = segunda).
  String novoTreinoNo(int d) {
    final dia = diasLongos[d];
    return _t(
      'Novo treino ${d < 5 ? 'na' : 'no'} ${dia.toLowerCase()}',
      'New workout on $dia',
      'Nuevo entreno el ${dia.toLowerCase()}',
    );
  }

  /// "21 de dezembro".
  String diaMes(DateTime d) => _t(
    '${d.day} de ${_mesesPt[d.month - 1]}',
    '${_mesesEn[d.month - 1]} ${d.day}',
    '${d.day} de ${_mesesEs[d.month - 1]}',
  );
  static const _mesesPt = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', //
    'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];
  static const _mesesEn = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', //
    'August', 'September', 'October', 'November', 'December',
  ];
  static const _mesesEs = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', //
    'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  String get sairDoApp => _t('Sair do app', 'Exit app', 'Salir de la app');
  String get menu => _t('Menu', 'Menu', 'Menú');
  String get moedas => _t('Moedas', 'Coins', 'Monedas');
  String nenhumTreinoEm(String dia) => _t(
    'Nenhum treino em $dia',
    'No workout on $dia',
    'Ningún entreno en $dia',
  );
  String get compartilharDia =>
      _t('Compartilhar o dia', 'Share day', 'Compartir día');
  String get compartilharSemana => _t(
    'Compartilhar a semana toda',
    'Share whole week',
    'Compartir toda la semana',
  );
  String get nenhumTreinoDiaCompartilhar => _t(
    'Nenhum treino neste dia para compartilhar.',
    'No workout this day to share.',
    'Ningún entreno este día para compartir.',
  );
  String get nenhumTreinoCadastrado => _t(
    'Nenhum treino cadastrado ainda.',
    'No workouts yet.',
    'Aún no hay entrenos.',
  );
  String get sairApp => _t('Sair do app?', 'Exit app?', '¿Salir de la app?');
  String get cancelar => _t('Cancelar', 'Cancel', 'Cancelar');
  String get fechar => _t('Fechar', 'Close', 'Cerrar');
  String get copiar => _t('Copiar', 'Copy', 'Copiar');
  String get copiado => _t('Copiado!', 'Copied!', '¡Copiado!');
  String get desfazer => _t('Desfazer', 'Undo', 'Deshacer');
  String get desfeito => _t('Desfeito', 'Undone', 'Deshecho');
  String get editar => _t('Editar', 'Edit', 'Editar');
  String get limpar => _t('Limpar', 'Clear', 'Limpiar');
  String get apagar => _t('Apagar', 'Delete', 'Borrar');
  String get blocoNotas => _t('Bloco de notas', 'Notes', 'Notas');
  String get novaNota => _t('Nova nota', 'New note', 'Nueva nota');
  String get notaTitulo => _t('Nota', 'Note', 'Nota');
  String get notaDica =>
      _t('Escreva sua nota...', 'Write your note...', 'Escribe tu nota...');
  String get nenhumaNota => _t(
    'Nenhuma nota ainda. Toque em “Nova nota” para criar a primeira.',
    'No notes yet. Tap “New note” to create the first one.',
    'Aún no hay notas. Toca “Nueva nota” para crear la primera.',
  );
  String notasQtd(int n) => _t(
    '$n ${n == 1 ? 'nota' : 'notas'}',
    '$n ${n == 1 ? 'note' : 'notes'}',
    '$n ${n == 1 ? 'nota' : 'notas'}',
  );
  String get excluirNota => _t('Excluir nota', 'Delete note', 'Borrar nota');
  String get limparNotasTitulo =>
      _t('Apagar todas as notas?', 'Delete all notes?', '¿Borrar todas?');
  String get limparNotasDesc => _t(
    'Isso apaga o texto de todas as notas. Dá para desfazer logo depois.',
    'This clears all notes. You can undo right after.',
    'Esto borra todas las notas. Puedes deshacer justo después.',
  );
  // Medidas corporais (peso + circunferências)
  String get medidas => _t('Medidas', 'Measurements', 'Medidas');
  String get medidasCorpo =>
      _t('Medidas do corpo', 'Body measurements', 'Medidas del cuerpo');
  String medicoesQtd(int n) => _t(
    '$n ${n == 1 ? 'medição' : 'medições'}',
    '$n ${n == 1 ? 'measurement' : 'measurements'}',
    '$n ${n == 1 ? 'medición' : 'mediciones'}',
  );
  String get novaMedicao =>
      _t('Nova medição', 'New entry', 'Nueva medición');
  String get editarMedicao =>
      _t('Editar medição', 'Edit entry', 'Editar medición');
  String get peso => _t('Peso', 'Weight', 'Peso');
  String get cintura => _t('Cintura', 'Waist', 'Cintura');
  String get braco => _t('Braço', 'Arm', 'Brazo');
  String get peito => _t('Peito', 'Chest', 'Pecho');
  String get coxa => _t('Coxa', 'Thigh', 'Muslo');
  String get data => _t('Data', 'Date', 'Fecha');
  String get salvar => _t('Salvar', 'Save', 'Guardar');
  String get salvo => _t('Salvo!', 'Saved!', '¡Guardado!');
  String get grafico => _t('Gráfico', 'Chart', 'Gráfico');
  String get medidasLegenda => _t(
    'Peso em kg · demais em cm. Toque num cartão para editar.',
    'Weight in kg · others in cm. Tap a card to edit.',
    'Peso en kg · resto en cm. Toca una tarjeta para editar.',
  );
  String get toqueNovaMedicao => _t(
    'Toque em “Nova medição” para registrar.',
    'Tap “New entry” to log it.',
    'Toca “Nueva medición” para registrarla.',
  );
  String get semDadosMetrica => _t(
    'Sem dados desta medida ainda.',
    'No data for this measure yet.',
    'Aún no hay datos de esta medida.',
  );
  String get nenhumaMedida => _t(
    'Nenhuma medição ainda. Toque em “Nova medição” para registrar peso e medidas.',
    'No entries yet. Tap “New entry” to log weight and measurements.',
    'Aún no hay mediciones. Toca “Nueva medición” para registrar peso y medidas.',
  );
  String get preenchaAlgo => _t(
    'Preencha pelo menos um valor.',
    'Fill in at least one value.',
    'Completa al menos un valor.',
  );
  String get desdeInicio =>
      _t('desde a 1ª', 'since first', 'desde la 1ª');
  String get vsAnterior =>
      _t('vs. anterior', 'vs. previous', 'vs. anterior');
  String get precisaDuasMedicoes => _t(
    'Registre pelo menos duas medições para ver o gráfico.',
    'Log at least two entries to see the chart.',
    'Registra al menos dos mediciones para ver el gráfico.',
  );
  String get excluirMedicao =>
      _t('Excluir medição', 'Delete entry', 'Borrar medición');
  String get excluirMedicaoDesc => _t(
    'Remover esta medição? Dá para desfazer logo depois.',
    'Remove this entry? You can undo right after.',
    '¿Quitar esta medición? Puedes deshacer justo después.',
  );

  String get modoLayout =>
      _t('Modo de layout', 'Layout mode', 'Modo de diseño');
  String get hoje => _t('Hoje', 'Today', 'Hoy');
  String get sequencia => _t('Sequência', 'Streak', 'Racha');
  String get semana => _t('Semana', 'Week', 'Semana');
  String get vsSemana =>
      _t('vs. semana passada', 'vs. last week', 'vs. semana pasada');

  // Check-in
  String get checkIn => _t('Check-in', 'Check-in', 'Check-in');
  String get calendario => _t('Calendário', 'Calendar', 'Calendario');
  String get galeria => _t('Galeria', 'Gallery', 'Galería');
  String get historico => _t('Histórico', 'History', 'Historial');
  String get nenhumDiaMarcado =>
      _t('Nenhum dia marcado', 'No day marked', 'Ningún día marcado');
  String diasTreinados(int n) => _t(
    '$n ${n == 1 ? 'dia' : 'dias'} treinados',
    '$n ${n == 1 ? 'day' : 'days'} trained',
    '$n ${n == 1 ? 'día' : 'días'} entrenados',
  );
  String get insigniasDoMes =>
      _t('Insígnias do mês', 'Badges of the month', 'Insignias del mes');
  String get mesPerfeito =>
      _t('Mês perfeito! ✨', 'Perfect month! ✨', '¡Mes perfecto! ✨');
  String get conquistasAtuais =>
      _t('Conquistas atuais', 'Current achievements', 'Logros actuales');
  String get nenhumaConquista => _t(
    'Nenhuma conquista ativa ainda. Complete treinos para conquistar!',
    'No active achievements yet. Complete workouts to earn them!',
    '¡Aún no hay logros activos. ¡Completa entrenos para conseguirlos!',
  );
  String get medalhas => _t('Medalhas', 'Medals', 'Medallas');
  String get trofeus => _t('Troféus', 'Trophies', 'Trofeos');
  String get trofeusDesc => _t(
    'Níveis mais longos (o Ouro pede progressão)',
    'Longest levels (Gold needs progress)',
    'Niveles más largos (Oro requiere progreso)',
  );
  String get diasSeguidos => _t(
    'Dias de treino seguidos',
    'Consecutive training days',
    'Días de entreno seguidos',
  );
  String get insignias => _t('Insígnias', 'Badges', 'Insignias');
  String get insigniasDesc => _t(
    'Estrelas ganhas em meses anteriores',
    'Stars earned in past months',
    'Estrellas ganadas en meses anteriores',
  );
  String get titulosPerdidos =>
      _t('Títulos perdidos', 'Lost titles', 'Títulos perdidos');
  String get titulosPerdidosDesc => _t(
    'Medalhas e troféus por falhas',
    'Medals and trophies lost by failures',
    'Medallas y trofeos perdidos por fallas',
  );
  String get historicoVazio =>
      _t('Histórico vazio', 'History empty', 'Historial vacío');
  String get historicoVazioDesc => _t(
    'As estrelas ganhas em meses anteriores e os títulos perdidos (por falhas) ficam guardados aqui, por mês.',
    'Stars from past months and lost titles (by failures) are saved here, by month.',
    'Las estrellas de meses anteriores y los títulos perdidos (por fallas) se guardan aquí, por mes.',
  );
  String get sequenciaAtual =>
      _t('Sequência atual', 'Current streak', 'Racha actual');
  String dias(int n) => _t(
    '$n ${n == 1 ? 'dia' : 'dias'}',
    '$n ${n == 1 ? 'day' : 'days'}',
    '$n ${n == 1 ? 'día' : 'días'}',
  );
  String get recorde => _t('Recorde', 'Record', 'Récord');
  String get diasNoTotal => _t('dias no total', 'days total', 'días en total');
  String get nenhumExercicioDia => _t(
    'Nenhum exercício marcado neste dia.',
    'No exercise marked this day.',
    'Ningún ejercicio marcado este día.',
  );
  String get marcarExercicio =>
      _t('Marcar exercício', 'Mark exercise', 'Marcar ejercicio');
  String get marcarQualExercicio => _t(
    'Marcar qual exercício?',
    'Mark which exercise?',
    '¿Marcar qué ejercicio?',
  );
  String get crieExerciciosPrimeiro => _t(
    'Crie exercícios nos treinos primeiro.',
    'Create exercises in workouts first.',
    'Crea ejercicios en los entrenos primero.',
  );

  // Progressao
  String get progressao => _t('Progressão', 'Progress', 'Progreso');
  String get desenvolvimento =>
      _t('Desenvolvimento', 'Development', 'Desarrollo');
  String get rating => _t('Rating', 'Rating', 'Rating');
  String get tendencia => _t('Tendência', 'Trend', 'Tendencia');
  String get seuRatingSemanas => _t(
    'Seu Rating nas últimas semanas.',
    'Your Rating in recent weeks.',
    'Tu Rating en las últimas semanas.',
  );
  String get ratingDesc => _t(
    'Rating 0–1000 = Consistência (0–400, % dos dias agendados nos últimos 28 dias — hoje é neutro) + Frequência (0–200, seu volume de treino) + Progressão (0–400, o quanto seus recordes — de repetições OU de peso — melhoraram nos últimos ~42 dias). Consistência é o alicerce; para passar do platô, bata recordes.',
    'Rating 0–1000 = Consistency (0–400, % of scheduled days in last 28 days — today is neutral) + Frequency (0–200, your training volume) + Progress (0–400, how much your records — reps OR weight — improved in ~42 days). Consistency is the base; to break the plateau, beat records.',
    'Rating 0–1000 = Consistencia (0–400, % de días programados en últimos 28 días — hoy es neutral) + Frecuencia (0–200, tu volumen) + Progreso (0–400, cuánto mejoraron tus récords — reps O peso — en ~42 días). La consistencia es la base; para superar el estancamiento, bate récords.',
  );
  String get nenhumaProgressao =>
      _t('Nenhuma progressão ainda', 'No progress yet', 'Aún no hay progreso');
  String get nenhumaProgressaoDesc => _t(
    'Ao editar um exercício, toque em “Adicionar à progressão” para registrar quantas repetições você fez. A evolução aparece aqui em barras.',
    'When editing an exercise, tap “Add to progress” to log how many reps you did. Progress appears here as bars.',
    'Al editar un ejercicio, toca “Añadir al progreso” para registrar cuántas reps hiciste. La evolución aparece aquí en barras.',
  );

  // Player
  String get voceCompletouTreino => _t(
    'Você completou o treino?',
    'Did you complete the workout?',
    '¿Completaste el entreno?',
  );
  String get todasRepsPlanejado => _t(
    'Todas as repetições, do jeito que você planejou.',
    'All reps, as you planned.',
    'Todas las reps, como planeaste.',
  );
  String get simCompletei => _t('Sim, completei', 'Yes, I did', 'Sí, completé');
  String get naoConseguiHoje =>
      _t('Não consegui hoje', 'Could not today', 'No pude hoy');
  String get treinoCompleto =>
      _t('Treino completo!', 'Workout complete!', '¡Entreno completo!');
  String get checkinConcluido =>
      _t('Check-in concluído', 'Check-in done', 'Check-in completado');
  String get fazParte => _t(
    'Faz parte do processo. O importante é não parar!',
    'It’s part of the process. The key is not to stop!',
    'Es parte del proceso. ¡Lo importante es no parar!',
  );
  String get esforcoConta => _t(
    'Seu esforço conta: metade da consistência e a sua sequência mantida.',
    'Your effort counts: half consistency and your streak kept.',
    'Tu esfuerzo cuenta: mitad de consistencia y tu racha mantenida.',
  );
  String get repetirTreino =>
      _t('Repetir treino', 'Repeat workout', 'Repetir entreno');
  String get tentarDeNovo =>
      _t('Tentar de novo', 'Try again', 'Intentar de nuevo');
  String get voltar => _t('Voltar', 'Back', 'Volver');

  // Dias
  List<String> get diasCurtos => switch (_idioma) {
    Idioma.en => ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    Idioma.es => ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'],
    Idioma.pt => ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'],
  };
  List<String> get diasLongos => switch (_idioma) {
    Idioma.en => [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ],
    Idioma.es => [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ],
    Idioma.pt => [
      'Segunda',
      'Terça',
      'Quarta',
      'Quinta',
      'Sexta',
      'Sábado',
      'Domingo',
    ],
  };
  List<String> get meses => switch (_idioma) {
    Idioma.en => [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ],
    Idioma.es => [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ],
    Idioma.pt => [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ],
  };
}
