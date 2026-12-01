import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MetaVerdeApp());

// Estimativa de impacto de CADA ação concluída, por categoria.
// TODO (dupla): ajustem os valores e anotem de onde vieram (fonte) na documentação.
const Map<String, Map<String, double>> impactos = {
  'Água': {'litros': 30.0, 'co2': 0.0},
  'Energia': {'litros': 0.0, 'co2': 0.5},
  'Lixo': {'litros': 0.0, 'co2': 0.3},
  'Transporte': {'litros': 0.0, 'co2': 1.2},
};

const int metaSemanal = 10; // quantidade de ações concluídas para bater a meta

class Habito {
  String titulo;
  String categoria;
  bool concluido;

  Habito({
    required this.titulo,
    required this.categoria,
    this.concluido = false,
  });

  Map<String, dynamic> toMap() => {
        'titulo': titulo,
        'categoria': categoria,
        'concluido': concluido,
      };

  factory Habito.fromMap(Map<String, dynamic> m) => Habito(
        titulo: m['titulo'],
        categoria: m['categoria'],
        concluido: m['concluido'],
      );
}

class MetaVerdeApp extends StatelessWidget {
  const MetaVerdeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meta Verde',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const TelaPrincipal(),
    );
  }
}

// ---------------------------------------------------------------
// TELA PRINCIPAL: lista de hábitos
// ---------------------------------------------------------------
class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  final List<Habito> _habitos = [];
  static const String _chave = 'habitos_salvos';

  @override
  void initState() {
    super.initState();
    // TODO (dupla): expliquem com suas palavras por que o carregamento é chamado aqui
    _carregar();
  }

  // TODO (dupla): comentem com suas palavras as etapas de SALVAR
  Future<void> _salvar() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = _habitos.map((h) => jsonEncode(h.toMap())).toList();
    await prefs.setStringList(_chave, lista);
  }

  // TODO (dupla): comentem com suas palavras as etapas de CARREGAR
  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = prefs.getStringList(_chave) ?? [];
    setState(() {
      _habitos
        ..clear()
        ..addAll(lista.map((s) => Habito.fromMap(jsonDecode(s))));
    });
  }

  Future<void> _adicionar() async {
    final controller = TextEditingController();
    String categoria = impactos.keys.first;

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Novo hábito'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                decoration:
                    const InputDecoration(labelText: 'O que você vai fazer?'),
              ),
              const SizedBox(height: 12),
              DropdownButton<String>(
                value: categoria,
                isExpanded: true,
                items: impactos.keys
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setDialog(() => categoria = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Adicionar'),
            ),
          ],
        ),
      ),
    );

    if (confirmou == true && controller.text.trim().isNotEmpty) {
      setState(() {
        _habitos.add(Habito(
          titulo: controller.text.trim(),
          categoria: categoria,
        ));
      });
      _salvar();
    }
  }

  void _alternarConcluido(int i) {
    setState(() => _habitos[i].concluido = !_habitos[i].concluido);
    _salvar();
  }

  void _remover(int i) {
    setState(() => _habitos.removeAt(i));
    _salvar();
  }

  @override
  Widget build(BuildContext context) {
    final concluidos = _habitos.where((h) => h.concluido).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meta Verde'),
        actions: [
          IconButton(
            icon: const Icon(Icons.eco),
            tooltip: 'Meu impacto',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TelaImpacto(habitos: _habitos),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Meta semanal (parte do diferencial criativo)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Meta da semana: $concluidos de $metaSemanal ações'),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (concluidos / metaSemanal).clamp(0.0, 1.0),
                  minHeight: 10,
                ),
              ],
            ),
          ),
          Expanded(
            child: _habitos.isEmpty
                ? const Center(child: Text('Nenhum hábito ainda. Toque no +'))
                : ListView.builder(
                    itemCount: _habitos.length,
                    itemBuilder: (context, i) {
                      final h = _habitos[i];
                      return ListTile(
                        leading: Checkbox(
                          value: h.concluido,
                          onChanged: (_) => _alternarConcluido(i),
                        ),
                        title: Text(
                          h.titulo,
                          style: TextStyle(
                            decoration: h.concluido
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: Text(h.categoria),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _remover(i),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _adicionar,
        child: const Icon(Icons.add),
      ),
    );
  }
}

// ---------------------------------------------------------------
// SEGUNDA TELA: resumo do impacto
// ---------------------------------------------------------------
class TelaImpacto extends StatelessWidget {
  final List<Habito> habitos;
  const TelaImpacto({super.key, required this.habitos});

  @override
  Widget build(BuildContext context) {
    double litros = 0;
    double co2 = 0;
    int concluidos = 0;

    for (final h in habitos) {
      if (h.concluido) {
        concluidos++;
        litros += impactos[h.categoria]!['litros']!;
        co2 += impactos[h.categoria]!['co2']!;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Meu impacto')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ações concluídas: $concluidos',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                leading: const Icon(Icons.water_drop),
                title: Text('${litros.toStringAsFixed(1)} litros de água'),
                subtitle: const Text('economizados (estimativa)'),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_off),
                title: Text('${co2.toStringAsFixed(1)} kg de CO₂'),
                subtitle: const Text('evitados (estimativa)'),
              ),
            ),
            const SizedBox(height: 16),
            Text(concluidos >= metaSemanal
                ? 'Meta semanal batida! 🌱'
                : 'Faltam ${metaSemanal - concluidos} ações para a meta semanal.'),
          ],
        ),
      ),
    );
  }
}
