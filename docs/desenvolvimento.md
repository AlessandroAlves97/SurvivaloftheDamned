# Guia de desenvolvimento

## Ambiente local

Use a edição Standard da Godot 4.7.2 e abra `project.godot`. A cena que inicia a partida é [`main_world.tscn`](../scenes/world/main_world.tscn). O projeto usa GDScript, o renderizador Compatibility e a física Jolt. O jogo usa os modelos e as texturas incluídos em `assets/`.

Ao executar pela linha de comando a partir da raiz, use o caminho do binário da Godot ou o comando `godot` se ele estiver no PATH. No Windows, prefira a edição do executável com sufixo `_console.exe` para ver o log.

```bash
godot --headless --path . --import
godot --headless --path . --quit-after 180
```

O primeiro comando importa os recursos de um clone limpo. O segundo abre a cena principal e encerra após 180 quadros. Para verificar shaders e interação, rode também pelo editor com **F5**.

Versione as cenas, scripts, recursos de origem e os arquivos `.uid` e `.import` associados. O cache local `.godot/` é recriado na importação.

## Onde editar

| Área | Arquivos principais |
| --- | --- |
| Cena principal, atmosfera, peixes e detritos | [`main_world.tscn`](../scenes/world/main_world.tscn), [`ocean_environment.gd`](../scripts/world/ocean_environment.gd), [`day_night_cycle.gd`](../scripts/world/day_night_cycle.gd) |
| Relevo, cavernas e pontos de interesse | [`seafloor_terrain.gd`](../scripts/world/seafloor_terrain.gd), [`seafloor_generator.gd`](../scripts/world/seafloor_generator.gd), [`seafloor.gdshader`](../shaders/seafloor.gdshader) |
| Ilhas, vegetação e coleta | [`island_relief.gd`](../scripts/world/island_relief.gd), [`island_population.gd`](../scripts/world/island_population.gd), [`island_resource.gd`](../scripts/world/island_resource.gd) |
| Corais e fauna | [`coral_habitat.gd`](../scripts/world/coral_habitat.gd), [`fish.gd`](../scripts/creatures/fish.gd), [`great_white_shark.gd`](../scripts/creatures/great_white_shark.gd) |
| Jogador, sobrevivência, ferramentas e animação | [`player.gd`](../scripts/player/player.gd), [`first_person_arms.gd`](../scripts/player/first_person_arms.gd), [`stone_axe_model.tscn`](../scenes/items/stone_axe_model.tscn), [`stone_pickaxe_model.tscn`](../scenes/items/stone_pickaxe_model.tscn) |
| Jangada, expansão e navegação | [`shipwreck_raft.gd`](../scripts/structures/shipwreck_raft.gd), [`raft_mast.gd`](../scripts/structures/raft_mast.gd), [`raft_helm.gd`](../scripts/structures/raft_helm.gd), [`paddle_motion.gd`](../scripts/player/paddle_motion.gd) |
| Cama, fogueira e combate | [`raft_bed.gd`](../scripts/structures/raft_bed.gd), [`raft_campfire.gd`](../scripts/structures/raft_campfire.gd), [`survival_combat.gd`](../scripts/items/survival_combat.gd), [`thrown_spear.gd`](../scripts/items/thrown_spear.gd) |
| Itens, receitas, menus e armazenamento | [`item_catalog.gd`](../scripts/items/item_catalog.gd), [`inventory_menu.gd`](../scripts/ui/inventory_menu.gd), [`chest_menu.gd`](../scripts/ui/chest_menu.gd), [`storage_chest.gd`](../scripts/structures/storage_chest.gd) |

## Como os sistemas se conectam

- O terreno carrega trechos de **64 × 64 m** ao redor do jogador. Os dados de altura são compartilhados pela malha, pela colisão e pelas consultas usadas para posicionar fauna, vegetação e a jangada.
- A população das ilhas usa uma semente fixa. Coletas, cortes e mineração ficam registrados durante a partida, inclusive quando uma ilha sai da área carregada. Reiniciar o jogo começa uma nova partida.
- Os itens e as receitas usam chaves do catálogo. Ao adicionar um item, registre o ícone, o nome e a descrição no catálogo. Para uma receita, registre as chaves e quantidades dos ingredientes no mesmo arquivo.
- A movimentação de itens entre inventário e baú usa a quantidade que o destino aceita. A capacidade é medida em unidades. O baú inicial usa a mesma lógica de armazenamento do baú fabricado e tem uma cena derivada própria para o visual e a capacidade.
- O modelo do baú inicial veio do Tripo Studio. O [GLB incluído](../assets/models/raft/starter_nautical_chest.glb) foi convertido para um formato importável pela versão da Godot usada no projeto.

## Roteiro de teste manual

1. **Partida e retorno à jangada.** Inicie com **F5**, colete madeira flutuante, entre na água e nade em direção a uma borda livre. A subida deve disparar perto do convés.
2. **Navegação.** Com o remo equipado, reme por cada lateral e dê ré. Repare o mastro com 8 madeiras e confirme que **E** alterna a vela após o conserto.
3. **Baús.** Abra o baú inicial e confirme o limite de 25 unidades. Arraste e dê dois cliques nos dois sentidos. Com o baú quase cheio, tente depositar uma pilha maior que o espaço disponível.
4. **Ilhas e machado.** Desembarque, colete fibras e pedra e fabrique o machado. Corte uma árvore, afaste-se e volte. O toco deve continuar no lugar. Quebre o baú inicial com itens guardados e confira a devolução ao inventário.
5. **Mergulho.** Visite uma área rasa, o naufrágio e uma área profunda. Confira a profundidade no HUD, a colisão do fundo e a distribuição de corais e peixes.
6. **Picareta e terreno.** Fabrique a picareta com 3 madeiras, 2 fibras e 2 pedras. Visite uma ilha maior e observe a transição da praia para a floresta. Mine rochas de tamanhos diferentes e confira se elas encolhem a cada golpe, mantêm o progresso após o trecho recarregar e rendem mais quando são maiores.
7. **Sobrevivência na jangada.** Encaixe um módulo à borda, atravesse a junção e confira a remada e o embarque pela nova borda. Instale a cama e a fogueira. Durma à noite e prepare um peixe com a fogueira acesa por faíscas.
8. **Combate.** Equipe a adaga e a lança. Confira que a adaga causa mais dano e que a lança acerta mais longe. Arremesse a lança e recolha o mesmo item depois que parar.
