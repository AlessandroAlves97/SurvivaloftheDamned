# Comparação de modelos do Sculta

Abra uma das cenas no Godot e execute com **F6**. À direita aparece a versão do Sculta. A marca **Atual** identifica a versão usada na partida. Os dois usam a mesma escala, câmera ortográfica e iluminação.

- Em [Objetos](../../../scenes/experiments/sculta_comparison.tscn), use **1**, **2** ou **3** para escolher o machado, a bússola ou o baú.
- Em [Peixes](../../../scenes/experiments/sculta_fish_comparison.tscn), use **1** a **4** para escolher Recife, Leque, Prateado e Lanterna. **Espaço** pausa ou retoma o nado dos dois exemplares.
- Arraste com o botão esquerdo para girar e use a roda para aproximar.
- **Tab** alterna entre lado a lado, modelo à esquerda e modelo à direita. **L** muda a luz. **R** restaura a vista.

## Edição

Os arquivos `.sculta` contêm as medidas em milímetros. O Sculta 0.5.1 exporta o GLB em metros com Y para cima. O código do jogo só precisa dos GLBs e do importador do Godot.

Para reconstruir um modelo depois de editar a fonte, execute nesta pasta o comando correspondente. Pelo MCP, use `eval` com `strict` e `scene` ativados e o destino em `out`. A opção de cena inclui todas as peças.

```powershell
sculta eval --strict --scene --out axe.glb axe.sculta
sculta eval --strict --scene --out compass.glb compass.sculta
sculta eval --strict --scene --out chest.glb chest.sculta
foreach ($fish in 'reef', 'fan', 'silver', 'angler') {
    sculta eval --strict --scene --out "fish/$fish.glb" "fish/$fish.sculta"
}
```

O [importador](../../../scripts/experiments/sculta_import.gd) reúne os componentes rígidos, mantém os pivôs de tampa e agulha e associa os materiais ao acabamento náutico do projeto. Preserve os prefixos `lid` e `needle` e os nomes dos materiais. O contador mostra os triângulos das malhas depois dessa importação. O GLB bruto contém também as superfícies ocultas das marcações do mostrador.

O [importador dos peixes](../../../scripts/experiments/sculta_fish_import.gd) agrupa as malhas por articulação. Preserve os prefixos `tail`, `left`, `right` e `lure` para que a cauda, as nadadeiras peitorais e a isca acompanhem o nado. As demais peças formam o corpo. Se mudar as proporções, confira as posições dos pivôs e da luz. Os dois exemplares usam os shaders do jogo e a animação de `Fish.animate_swim()`.

A partida usa o [peixe-lanterna do Sculta](fish/angler.glb). A versão dele feita no Blender continua disponível na comparação. Os demais modelos do Sculta são estudos visuais.
