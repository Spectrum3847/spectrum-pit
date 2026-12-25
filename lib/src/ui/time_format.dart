String clockTime(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:'
    '${t.minute.toString().padLeft(2, '0')}';

String shortDateTime(DateTime t) =>
    '${t.month.toString().padLeft(2, '0')}/'
    '${t.day.toString().padLeft(2, '0')} ${clockTime(t)}';
