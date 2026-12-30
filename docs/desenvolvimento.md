# Guia de desenvolvimento

## Ambiente local

Use a edição Standard da Godot 4.7.2 e abra `project.godot`. **F5** abre [`main_menu.tscn`](../scenes/ui/main_menu.tscn). Para testar o mundo diretamente, abra [`main_world.tscn`](../scenes/world/main_world.tscn) e pressione **F6**. O projeto usa GDScript, o renderizador Compatibility e a física Jolt. O jogo usa os modelos e as texturas incluídos em `assets/`.

Ao executar pela linha de comando a partir da raiz, use o caminho do binário da Godot ou o comando `godot` se ele estiver no PATH. No Windows, prefira a edição do executável com sufixo `_console.exe` para ver o log.

```bash
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --quit-after 280
```

O primeiro comando importa os recursos de um clone limpo. O projeto usa `editor/import/use_multiple_threads=false` para evitar um encerramento intermitente da Godot 4.7.2 no Windows durante a primeira importação das fontes e do áudio do menu. Essa opção só afeta a importação no editor. O segundo percorre a abertura e encerra após 280 quadros. Para verificar shaders e interação, rode também pelo editor com **F5**.

Versione as cenas, scripts, recursos de origem e os arquivos `.uid` e `.import` associados. O cache local `.godot/` é recriado na importação.

Para trabalhar com o Codex em outro computador, instale as skills na raiz do projeto com `npx skills add gamedev-skills/awesome-gamedev-agent-skills -y`. O [arquivo de versões](../skills-lock.json) registra as revisões usadas e o [AGENTS.md](../AGENTS.md) orienta a escolha da skill. A pasta `.agents/skills/` é local. A Godot e os testes funcionam sem essas ferramentas.

## Testes de integração

Após a importação, execute na raiz do projeto com Godot 4.7.2. Os testes dispensam plugins.

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/test_expedition.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_inventory.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_navigation.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_harvest.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_nautical_art.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_first_person_arms.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_chart.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_voyage.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_player_motion.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_controls.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_main_menu.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_voyage_slots.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_marine_combat.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_survival.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_geography.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_cavern_layout.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_caverns.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_metallurgy.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_bases.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_hammer.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_furniture.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_relocation.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_villages.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_trade.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_raids.gd
godot --headless --path . --fixed-fps 60 --script res://tests/test_shipyard.gd
```

O primeiro cobre o barril, o ciclo de luz, os pontos de embarque e renascimento, a pesca, a pausa e as opções gráficas. O segundo simula teclado e mouse para validar inventário, barra rápida, receitas, consumo e perda de itens. O terceiro confere o relógio, os rumos da bússola, o saque e a persistência dos baús entre visitas, além das malhas marinhas e da escala do tubarão. O quarto exercita queda e consumo de frutas, plantio, recarga de terreno, bloqueio por construções e renovação em outro trecho da ilha. O quinto valida os ícones, os baús, as prévias de construção, as bordas da jangada, a vela, o timão e a cena de comparação. O sexto verifica a articulação das mãos, a distância entre os dedos durante o nado, o apoio ao subir, a pegada do remo e da vara e a volta ao repouso. O sétimo cobre a carta, as marcas, os controles, a troca de regiões e o encaixe da cama no convés reduzido. O oitavo testa espaços vazios, soco, colheita por mira, restauração do mundo, pilotagem e recuperação da gravação anterior em um arquivo exclusivo para teste. O nono testa a pausa visual, a altura sob obstáculos, a corrida, o nado rápido, a distribuição das pilhas e o consumo na hora da mordida. Também confere o alinhamento do punho e a orientação da palma com cada fruta.

O décimo testa a captura de teclas e botões do mouse, os dois modos de corrida em terra e na água, a perda de foco, as trocas de atalhos, as dicas e a persistência em um arquivo temporário. O teste do menu principal simula teclado e mouse, alterna entre as cenas, guarda preferências e recupera uma viagem pela cópia de segurança. O teste de múltiplas viagens confere a importação, o salvamento automático, a troca de vaga, o cancelamento e a recuperação após interrupção. Rode os testes de inventário, colheita, carta, movimento, viagem, múltiplas viagens, atalhos e menu principal também sem `--headless` para conferir a captura do mouse. Confira a contagem de falhas e eventuais erros no log. Os shaders precisam ser conferidos também no modo gráfico.

O [teste de combate marinho](../tests/test_marine_combat.gd) usa uma viagem temporária. Exercita os golpes, a mordida, o descarregamento de setores, a volta dos tubarões, a barra de vida e o preparo da carne.

O [teste do martelo](../tests/test_hammer.gd) cobre os golpes, o custo dos reparos, o retorno de materiais, o apoio das extensões, os móveis sobre as peças retiradas e o salvamento dos danos.

O [teste de reposicionamento](../tests/test_relocation.gd) verifica os giros, o recolhimento com o martelo e a troca de mobília entre convés e fundação com salvamento durante o transporte.

O [teste de mobília](../tests/test_furniture.gd) monta um abrigo, usa os quatro objetos e retoma a partida com uma fundição e um cozimento em andamento. O [teste de bases](../tests/test_bases.gd) cobre custo, encaixe, passagem pela porta, dano, melhoria, colapso e retomada da partida. O [teste de metalurgia](../tests/test_metallurgy.gd) cobre as galerias terrestres, o uso da fornalha, a fabricação das ferramentas e a persistência do desgaste. O [teste de sobrevivência](../tests/test_survival.gd) verifica o cantil, o projeto do destilador, a retomada da destilação, o alerta de subida e o áudio subaquático. O [teste de geografia](../tests/test_geography.gd) verifica 200 sementes, duas novas viagens completas e a compatibilidade dos arquivos. O [teste do recorte](../tests/test_cavern_layout.gd) verifica o espaço das aberturas de cada gruta em 200 mapas. O [teste das cavernas](../tests/test_caverns.gd) verifica as duas entradas, o teto, a fauna, o contato dos veios com a parede, a mira nas pontas, os golpes submersos e a renovação dos veios após sair da região ou carregar uma partida.

Para comparar o custo de geração em CPU, execute `godot --headless --path . --script res://tests/benchmark_terrain.gd` na mesma máquina, sem outros testes em execução. O resultado mede o tempo das chamadas que geram terreno. Para medir quadros por segundo, use o jogo com renderização.

## Onde editar

| Área | Arquivos principais |
| --- | --- |
| Abertura, opções e troca de cenas | [`main_menu.gd`](../scripts/ui/main_menu.gd), [`options_menu.tscn`](../scenes/ui/options_menu.tscn), [`voyage_flow.gd`](../scripts/world/voyage_flow.gd), [arte e som](arte-abertura.md) |
| Mundo, atmosfera, peixes e detritos | [`main_world.tscn`](../scenes/world/main_world.tscn), [`ocean_environment.gd`](../scripts/world/ocean_environment.gd), [`day_night_cycle.gd`](../scripts/world/day_night_cycle.gd) |
| Ondas, flutuação e profundidade da água | [`ocean_surface.gd`](../scripts/world/ocean_surface.gd), [`ocean.gdshader`](../shaders/ocean.gdshader), [`floating_wood.gd`](../scripts/items/floating_wood.gd), [`salvage_barrel.gd`](../scripts/items/salvage_barrel.gd) |
| Instrumentos, braços e mãos | [`navigation_instruments.gd`](../scripts/items/navigation_instruments.gd), [`first_person_arms.gd`](../scripts/player/first_person_arms.gd), [`hand_meshes.gd`](../scripts/player/hand_meshes.gd) |
| Atalhos e modo de corrida | [`control_bindings.gd`](../scripts/player/control_bindings.gd), [`options_menu.gd`](../scripts/ui/options_menu.gd), [`player.gd`](../scripts/player/player.gd) |
| Agachamento, passada e alimentação | [`player_stance.gd`](../scripts/player/player_stance.gd), [`stride_motion.gd`](../scripts/player/stride_motion.gd), [`meal_motion.gd`](../scripts/player/meal_motion.gd) |
| Estado do jogador e tela de morte | [`status_bars.gd`](../scripts/ui/status_bars.gd), [`survival_overlay.gd`](../scripts/ui/survival_overlay.gd) |
| Pesca e modelos em primeira pessoa | [`line_fishing.gd`](../scripts/player/line_fishing.gd), [`fishing_kit.gd`](../scripts/items/fishing_kit.gd) |
| Convés e amarrações | [`raft_details.gd`](../scripts/structures/raft_details.gd), [`timber.gdshader`](../shaders/timber.gdshader) |
| Relevo, cavernas e pontos de interesse | [`seafloor_terrain.gd`](../scripts/world/seafloor_terrain.gd), [`seafloor_generator.gd`](../scripts/world/seafloor_generator.gd), [`seafloor.gdshader`](../shaders/seafloor.gdshader) |
| Ilhas, vegetação e coleta | [`island_relief.gd`](../scripts/world/island_relief.gd), [`island_population.gd`](../scripts/world/island_population.gd), [`island_cache.gd`](../scripts/world/island_cache.gd), [`island_resource.gd`](../scripts/world/island_resource.gd) |
| Frutas e plantio | [`fruit_models.gd`](../scripts/items/fruit_models.gd), [`fruit_pickup.gd`](../scripts/world/fruit_pickup.gd), [`island_population.gd`](../scripts/world/island_population.gd) |
| Vegetação e rochas | [`island_grove.glb`](../assets/models/islands/island_grove.glb), [`island_prop_meshes.gd`](../scripts/world/island_prop_meshes.gd), [`island_grove.gdshader`](../shaders/island_grove.gdshader) |
| Modelos marinhos | [`marine_mesh.gd`](../scripts/creatures/marine_mesh.gd), [`fish_models.gd`](../scripts/creatures/fish_models.gd), [`anglerfish.gd`](../scripts/creatures/anglerfish.gd), [`blender_fish.gd`](../scripts/creatures/blender_fish.gd), [`angler.glb`](../assets/models/sculta/fish/angler.glb), [`anglerfish.gdshader`](../shaders/anglerfish.gdshader), [`great_white.glb`](../assets/models/creatures/great_white.glb), [`shark_skin.gdshader`](../shaders/shark_skin.gdshader) |
| Arcos, corais e fauna | [`reef_meshes.gd`](../scripts/world/reef_meshes.gd), [`coral_habitat.gd`](../scripts/world/coral_habitat.gd), [`fish.gd`](../scripts/creatures/fish.gd), [`great_white_shark.gd`](../scripts/creatures/great_white_shark.gd) |
| Jogador, sobrevivência, ferramentas e animação | [`player.gd`](../scripts/player/player.gd), [`first_person_arms.gd`](../scripts/player/first_person_arms.gd), [`stone_axe_model.tscn`](../scenes/items/stone_axe_model.tscn), [`stone_pickaxe_model.tscn`](../scenes/items/stone_pickaxe_model.tscn) |
| Jangada, expansão e navegação | [`shipwreck_raft.gd`](../scripts/structures/shipwreck_raft.gd), [`raft_mast.gd`](../scripts/structures/raft_mast.gd), [`raft_helm.gd`](../scripts/structures/raft_helm.gd), [`paddle_motion.gd`](../scripts/player/paddle_motion.gd) |
| Cama, fogueira e combate | [`raft_bed.gd`](../scripts/structures/raft_bed.gd), [`raft_campfire.gd`](../scripts/structures/raft_campfire.gd), [`survival_combat.gd`](../scripts/items/survival_combat.gd), [`thrown_spear.gd`](../scripts/items/thrown_spear.gd) |
| Itens, receitas, menus e armazenamento | [`item_catalog.gd`](../scripts/items/item_catalog.gd), [`inventory_menu.gd`](../scripts/ui/inventory_menu.gd), [`chest_menu.gd`](../scripts/ui/chest_menu.gd), [`storage_chest.gd`](../scripts/structures/storage_chest.gd) |

## Combate e fauna

- Cada animal de combate cria uma instância de [CreatureHealth](../scripts/creatures/creature_health.gd) em `vitals`. Implemente `receive_weapon_hit(damage, attacker)` no animal e encaminhe o impacto para `vitals.hit`. Use o sinal `damaged` para a reação e `died` para a recompensa única. O golpe letal dispara apenas `died`. Ao carregar a viagem, use `restore`.
- O raio de [combate](../scripts/items/survival_combat.gd) testa os sólidos da camada 1 e as áreas de acerto da camada 4 (máscara 8). Coloque a `Area3D` como filha direta do animal. O próprio jogador determina o instante de contato na animação. Os peixes continuam coletáveis.
- Antes de morder, o tubarão sinaliza o bote com o corpo e a mandíbula. O branco se aproxima de frente e o martelo tenta contornar o mergulhador. Ao perder a linha de visão, o tubarão procura a última posição conhecida por alguns segundos. Os comuns também podem fugir quando gravemente feridos.
- Os [territórios](../scripts/world/shark_territories.gd) incluem a profundidade. A espécie e a variante são estáveis por setor. O oceano carrega os setores em um raio de 56 m e libera os animais além de 71 m. No limite de 8, uma patrulha distante pode ceder espaço a outra próxima. O tempo de reposição conta 900 segundos de jogo. O salvamento inclui ferimentos fora da área ativa, prazos, postas ainda na água e o alimento na fogueira.
- Os dois [territórios Apex](../scripts/world/apex_waters.gd) ficam em mar aberto, com um raio livre de 96 m. A carta registra a caveira ao entrar nos 66 m centrais e guarda a descoberta por viagem. A caveira branca identifica o território mesmo durante a reposição do chefe. Passe o mouse sobre ela para consultar a espécie, inclusive quando o marcador aparecer na borda da carta. O carregamento usa a distância horizontal ao centro, com entrada a 110 m e saída a 135 m.
- Para cada novo chefe, use `register_boss` no [registro da carta](../scripts/world/chart_log.gd) antes de carregar a viagem. Informe um identificador estável, nome, centro do território no plano XZ e raio de descoberta. A [carta](../scripts/ui/sea_chart.gd) usa o mesmo padrão para todos os chefes terrestres e marinhos. A caveira branca com contorno preto surge ao explorar o território e o cartão mostra o nome ao passar o mouse. A descoberta pertence à viagem e independe da presença do chefe em cena.
- Na apunhalada, o punho gira durante a preparação. O braço avança no eixo da lâmina até a ponta chegar à mira no instante do acerto. O [rastro](../scripts/effects/apex_wake.gd) acompanha o recorte da cauda de cada espécie e guarda 2,7 segundos de movimento para desenhar as curvas.
- O [martelo](../assets/models/creatures/hammerhead.glb) e a [posta](../assets/models/creatures/shark_steak.glb) usam cores de vértice do Blender. O [movimento](../shaders/shark_motion.gdshaderinc) é compartilhado entre a pele e a aura dos Apex. Cada fogueira doura sua própria posta em cinco segundos.
- Para acrescentar outra carne, registre suas duas formas em [ItemCatalog](../scripts/items/item_catalog.gd), associe os identificadores em `ROASTS`, defina os nutrientes em `SEAFOOD` e adapte as malhas da mão e do espeto. A fogueira prioriza o alimento cru equipado.

## Bases terrestres

Com o martelo de cobre equipado, mire fora de peças danificadas e use o botão direito para abrir o [menu de construção](../scripts/ui/build_menu.gd). Escolha a peça, mire e confirme com o botão esquerdo. A prévia verde permite construir. A vermelha indica o impedimento. Esc cancela a ferramenta de construção e devolve o golpe normal.

- A primeira fundação precisa de uma clareira seca, com baixa inclinação e fora das entradas de cavernas. Para ampliar, mire perto de uma borda. O [construtor](../scripts/structures/land_builder.gd) usa lados de 3,2 m e uma única parede por divisa. Paredes, janelas e portas encaixam nas quatro bordas. O telhado precisa da fundação e de pelo menos uma lateral.
- Para mobiliar, equipe um baú, cama, fogueira ou fornalha na barra rápida e mire no convés ou na fundação. A prévia começa alinhada à câmera. Gire a roda do mouse para cima (direita) ou para baixo (esquerda) em passos de 90°. Depois do primeiro giro, a direção fica fixa em relação ao piso. O clique esquerdo confirma a prévia verde. Na base, cada objeto precisa caber por inteiro em uma fundação e deixar espaço para as paredes e portas.
- Para mover, equipe o martelo de cobre, mire de perto e pressione **R**. O atalho pode ser alterado em **Opções → Atalhos**. O móvel vai para a mão se tiver espaço ou uma pilha na barra rápida. Caso contrário, fica na mochila. É possível levá-lo do convés para uma base e vice-versa. O baú inicial e os baús encontrados no cenário permanecem fixos.
- O [último móvel recolhido](../scripts/items/packed_furniture.gd) sai primeiro da pilha. O baú conserva a carga e o desgaste das ferramentas. Esvazie-o antes de guardá-lo em outro baú. O cozimento, a destilação e a fundição ficam suspensos durante o transporte e continuam ao recolocar a estação. Use **E** para interagir.
- Cada fundação guarda a [mobília](../scripts/structures/furniture.gd) em coordenadas locais. A melhoria do piso mantém os objetos. Se a fundação cair em combate, o inventário recebe a mobília, o conteúdo dos baús e o destilador instalado. O jogador recupera o produto pronto ou o ingrediente de um preparo interrompido. O combustível gasto não é devolvido.
- Use E na porta ou no batente. Portas externas têm degraus que somem ao encaixar uma fundação vizinha.
- **Melhorar estrutura** afeta a peça na mira e restaura sua vida. Madeira e palha têm 100 PV. Seis madeiras reforçam para 240 PV, oito pedras elevam para 480 PV e quatro barras de ferro para 960 PV. As [regras](../scripts/structures/build_rules.gd) concentram custos e vida. Cada construção ou melhoria consome um uso do martelo.
- Cada [peça](../scripts/structures/base_piece.gd) recebe impactos de armas e ferramentas. Destruir uma fundação derruba sua cobertura e as laterais sem apoio. Uma parede compartilhada permanece enquanto uma das fundações existir. Perder a última lateral também derruba o telhado.

### Desmontagem e conserto

Cancele a prévia de construção com **Esc** e equipe o [martelo de cobre](../scripts/structures/hammer_work.gd). Mantenha a mira na mesma peça até o impacto. O alcance é de 3,1 m.

- **Clique esquerdo** tira 25% da vida máxima. Uma peça intacta precisa de quatro golpes. A mira avisa antes do último. A desmontagem devolve metade de cada material da receita original e de cada melhoria, arredondada para baixo com mínimo de uma unidade por material. Um módulo de convés devolve duas madeiras e uma fibra.
- **Clique direito** em uma peça danificada restaura toda a vida. A mira mostra o custo antes do golpe. O cálculo usa a receita do nível atual, multiplicada pela fração de vida perdida e por 0,75, com arredondamento para cima. Sem os recursos necessários, a peça, a mochila e o martelo permanecem como estavam.
- A desmontagem recolhe automaticamente os móveis que ficariam sem apoio, com a carga e os preparos em andamento. Na base, peças que caem por perda de apoio também devolvem materiais. Destruição em combate não devolve materiais de construção.
- O convés original é fixo. Se a remoção de uma extensão fosse separar outra da jangada, o último golpe fica bloqueado. Desmonte primeiro os módulos externos ou crie outra ligação com o convés.

## Da jangada ao brigue

Os três cascos do jogador vêm do Blender 2.79. Os arquivos [balandra.glb](../assets/models/raft/balandra.glb), [escuna.glb](../assets/models/raft/escuna.glb) e [brigue.glb](../assets/models/raft/brigue.glb) usam metros, origem na linha d'água e proa voltada para −Z. Na reexportação, mantenha os nomes dos objetos e as coordenadas UV. A malha `RaisedCloth` usa U para os painéis de lona e V para a distância à verga. Os cabos `Sheets` acompanham a vela aberta. `StandingRig` permanece visível com a vela recolhida.

O Godot controla as colisões, o porão, a escotilha e o timão. As portinholas, os canhões e as âncoras são detalhes visuais.

Encaixe até quatro módulos adicionais de convés, conserte o mastro e instale o timão. Para evoluir, fique no convés superior, em mar aberto, com a embarcação parada, a vela recolhida e as amarras soltas. Abra **Inventário → Estaleiro**. O painel mostra as quantidades disponíveis e avisa se falta espaço ou profundidade. Cada linha da tabela indica o custo daquela etapa.

| Casco | Convés principal | Madeira | Fibra | Barras de cobre | Barras de estanho | Barras de ferro |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Balandra | 6,3 × 10,5 m | 28 | 10 | 2 | — | — |
| Escuna | 8,4 × 14,7 m | 48 | 18 | 4 | 3 | — |
| Brigue | 10,5 × 18,9 m | 76 | 28 | 6 | 5 | 4 |

- A transformação incorpora as extensões ao casco. A partir da balandra, cada etapa substitui o casco inteiro. Móveis que perderiam apoio ou bloqueariam a passagem voltam para a mochila com a carga e os preparos em andamento.
- Mire na escotilha à esquerda do centro do convés e use **Interagir** para entrar no porão. Volte pela escada. Cada melhoria acrescenta um baú junto à proa. É possível instalar e recolher móveis em ambos os pisos.
- Da jangada inicial ao Brigue, assumir o timão ativa a [câmera em terceira pessoa](../scripts/player/helm_camera.gd). Mova o mouse para olhar em volta e gire a rodinha para cima para aproximar ou para baixo para afastar. A distância se adapta ao porte da embarcação e o ajuste é mantido ao reassumir o timão na mesma sessão.
- Após dois segundos sem mover o mouse, a câmera volta gradualmente para trás da embarcação em movimento e conserva a inclinação escolhida. Segure **T** para consultar o relógio. Soltar o timão restaura a primeira pessoa. O [teste da câmera](../tests/test_helm_camera.gd) verifica os quatro portes, os limites do zoom, o retorno da carta e do relógio e o carregamento no timão.
- Para subir da água, nade de frente para uma das escadas laterais a meia-nau. No timão, **W** abre as velas, **S** as recolhe e, se mantido, dá ré. **A/D** alteram o rumo e **E** solta o timão. Os atalhos respeitam as configurações do jogador.
- [Dimensões e custos](../scripts/structures/ship_plans.gd) são compartilhados pelo painel e pelo [Estaleiro](../scripts/structures/shipyard.gd). O [teste de navegação e carga](../tests/test_shipyard.gd) verifica a conversão, a atracação, as escadas, a mobília, o salvamento no porão e a compatibilidade com jangadas antigas.

## Vilas costeiras

Em **Novo jogo**, a geração 5 reserva uma ilha grande para uma vila e, quando uma ilha secundária tem espaço, cria outra. Pelo menos uma das grandes continua livre para construir. As viagens anteriores e a cena de teste aberta com F6 conservam a geografia original.

Cada [vila](../scripts/world/coastal_village.gd) tem três casas, uma loja de mantimentos, uma ferraria e um píer. O [plano do porto](../scripts/world/harbor_site.gd) orienta o relevo e restringe o plantio e a renovação dos recursos na área ocupada. O martelo bloqueia fundações em toda a ilha.

- Aproxime a jangada da lateral do píer, mire nas tábuas ou em um dos postes e use **Interagir** (E por padrão). Atracar recolhe a vela e interrompe o movimento. A mesma ação solta as amarras.
- Use uma cama da vila para definir onde renascer. À noite, a ação também avança até o amanhecer. Durante o dia, use de novo a cama marcada para voltar a renascer na jangada.
- A viagem guarda os identificadores da cama e do porto. Ao carregar, o jogo confere se a cama existe e se há uma borda da jangada ao alcance das amarras.
- O [teste das vilas](../tests/test_villages.gd) verifica a distribuição em 200 mapas, o trajeto a pé, a proteção da ilha, a atracação e o retorno após salvar longe do porto.

### Comércio em Ouro

Mire no vendedor e use **Interagir** (E por padrão). Escolha **Comprar** ou **Vender**, selecione o item e ajuste a quantidade. A tela mostra o valor total da troca e o saldo previsto. Esc ou Tab fecha o balcão. A compra usa o mesmo sistema de coleta que prioriza a barra rápida.

- **Rosa** negocia mantimentos, fibras e varas de pesca. Aceita também carne de tubarão crua.
- **Bento** vende ferramentas básicas, armas simples, madeira, pedra e carvão. Compra também minérios, barras e ferramentas de metal. Paga por cada ferramenta conforme a durabilidade restante, na mesma ordem de uso da pilha.
- As vendas pagam em moedas. Cada pilha tem até **999 moedas** e ocupa um espaço na barra, na mochila ou no baú. Com o inventário aberto, clique com o botão direito para largar a pilha. Ao morrer, você deixa as moedas que carregava numa bolsa recuperável.
- Use **Interagir** no cofre da hospedaria com a placa **Banco** para depositar ou sacar. O saldo pertence ao personagem daquela viagem e fica disponível em todas as vilas, inclusive depois da morte. As lojas gastam as moedas em mãos primeiro e descontam do Banco apenas a diferença.

Os [catálogos e preços](../scripts/items/market.gd) são fixos. Cada balcão tem estoque ilimitado e permite até 99 unidades por troca, respeitando o limite de ferramentas únicas. O [teste de comércio](../tests/test_trade.gd) cobre a interação com os vendedores, as trocas, o desgaste e o salvamento.

### Piratas e abordagem

- A viagem mantém até dois acampamentos em ilhas diferentes e dois navios em patrulha. Os acampamentos evitam vilas, baús de náufrago e bases. Ao derrotar o grupo, começa uma espera de 10 minutos de jogo até a próxima incursão em outra ilha.
- Cada grupo tem um atirador. Os demais piratas usam espadas de ferro. Saia da linha de tiro durante a mira para desviar do disparo. Cada pirata deixa de 2 a 9 moedas e tem 9% de chance de deixar a própria arma. Atiradores também deixam três munições.
- Os navios param quando você se aproxima. Nade em direção à escada lateral para subir. Os 1 a 3 baús de cada embarcação permitem apenas retiradas. Quando todos estiverem vazios, desembarque e afaste-se para encerrar a abordagem. Outra patrulha surge após 15 minutos de jogo. O casco não pode ser destruído nem pilotado.
- Para forjar a espada de estanho, equipe uma barra de estanho e use **Interagir** na fornalha. A receita consome duas barras, uma madeira e um carvão. Recolha a espada após 14 segundos. Ela causa 43 de dano por golpe e dura 85 usos, contra 58 de dano e 240 usos da espada de ferro.

O [teste de piratas e Banco](../tests/test_raids.gd) verifica pilhas, depósitos, morte, combate, abordagem, saque parcial, retorno dos encontros e retomada da viagem.

## Como os sistemas se conectam

- A superfície envia as três ondas e o tempo de animação ao shader. Durante a pausa, só a superfície avança a fase das ondas. A fogueira mantém o efeito das chamas com os contadores parados e o jogador aplica a respiração ao conjunto dos braços. A boia, o barril e as tábuas usam `OceanSurface.height_at()` com a mesma fase. A água usa 180 intervalos por eixo num plano de 1.200 m. Ao mudar a subdivisão, ajuste também a distribuição da grade no shader.
- A pesca recebe o comando no evento de entrada e valida o lançamento durante o passo de física. A linha tem os estados de repouso, lançamento, espera e fisgada. Somente o sinal `caught` credita o peixe ao jogador.
- A jangada compartilha malhas entre os módulos do mesmo tamanho e variante. O teste da área ocupada pelos móveis serve à construção, ao embarque e ao renascimento.
- O terreno carrega trechos de **64 × 64 m** ao redor do jogador. Os dados de altura são compartilhados pela malha, pela colisão e pelas consultas usadas para posicionar fauna, vegetação e a jangada.
- O carregamento dos trechos vizinhos distribui amostragem, malha e vegetação por vários quadros. O trecho do jogador precisa ter colisão imediatamente ao embarcar ou mudar de região.
- **Novo jogo** sorteia a semente da [geografia da viagem](../scripts/world/voyage_layout.gd). A geração 5 distribui de 7 a 10 ilhas, inclusive a primeira, e varia a vegetação, o relevo, o bosque de algas, a caldeira, as cavernas, os destroços, o naufrágio e os territórios Apex. A abertura direta de `main_world.tscn` com **F6** usa o mapa clássico para testes.
- `IslandPopulation.advance` usa o relógio da física, independente do horário solar. Ajuste `RENEW_SECONDS` e `GROW_SECONDS` para balancear os prazos. Cada recurso conserva seu identificador ao mudar de trecho. O sistema verifica a altura, o declive, as mudas e os corpos de colisão antes de renovar. Uma estrutura terrestre precisa de um corpo de colisão que cubra sua base.
- `ItemCatalog.FRUITS` define nutrição e o item recebido após comer. Cada fruto ou cacho tem uma área na camada 16, detectada por `FruitRay` sem a coleta por proximidade. A máscara de colheita da árvore acompanha a carga dos trechos, o uso do machado e o salvamento. A copa volta a produzir após 600 segundos. A renovação automática se aplica às árvores silvestres. O jogador decide onde replantar as cultivadas.
- O baú da jangada começa com uma bússola, duas fibras e um cantil metálico cheio. Cada acampamento guarda seu próprio saque. O baú do primeiro acampamento contém uma pedra e uma argila. Os demais contêm fibras e pedra, com 60% de chance de uma bússola.
- O cantil permanece na mochila após a morte de quem o carrega. Não há receita. Use **G** para beber. Com o cantil vazio, use **G** na chuva com a cabeça fora d’água ou mergulhe e use **G** para recolher água do mar. **G** descarta a água salgada.
- Partindo da posição inicial da jangada, siga o rumo do barril até o casco submerso. A dica da receita do destilador informa o rumo e a distância. Abra o baú do naufrágio para aprender a receita. Instale o destilador com **E** numa fogueira livre. Com fogo e o cantil de água salgada equipado, use **E** para iniciar e aguarde 18 segundos antes de recolher o cantil com **E**.
- O [recorte das cavernas](../scripts/world/cavern_cut.gd) usa os mesmos triângulos para o terreno e a colisão, inclusive nas divisas. O trecho central mantém os [depósitos e animais](../scripts/world/seabed_caverns.gd). A migração da geração 2 preserva as coordenadas horizontais e os identificadores de mineração. Se a posição antiga cair dentro da rocha, o personagem reaparece acima do leito. A geração distribui de 10 a 14 passagens com duas entradas, identificáveis pelos corais luminosos. [Arraias e águas-vivas](../scripts/creatures/cave_fauna.gd) são fauna ambiente. Os modelos `eagle_ray.glb` e `sea_nettle.glb` foram criados no Blender 2.79. O [shader](../shaders/cave_fauna.gdshader) anima as duas espécies e a campânula translúcida usa uma segunda superfície. Cardumes e tubarões usam o topo da rocha como limite de nado.
- Mire no [veio](../scripts/world/marine_deposit.gd) e golpeie com a picareta. As pedras e uma jazida metálica ficam no piso de cada gruta. Os outros [veios](../scripts/world/ore_seam.gd) acompanham as paredes e perdem relevo com os golpes. As ramificações de um mesmo veio compartilham o desgaste e o saque. O piso de cada gruta acompanha o relevo local e fica cerca de 9 a 10 m abaixo do fundo ao redor. As grutas do recife têm pedra e cobre. Na faixa intermediária aparecem também estanho e ferro. Nas galerias mais distantes há ainda titânio. A picareta de cobre já extrai ferro. Para o titânio é preciso usar uma picareta de ferro ou de titânio. O desgaste persiste por jazida e a reposição ocorre 600 segundos de jogo após o último golpe que esgotou o veio.
- A partir da geração 4, as ilhas maiores têm galerias secas com duas entradas, carvão e cobre. A geração 3 mantém o relevo original. O carvão também aparece nas ilhas a céu aberto e nas entradas das grutas submersas.
- Fabrique a [fornalha](../scripts/structures/raft_furnace.gd) com seis pedras e dois carvões e coloque-a no convés ou em uma fundação. Equipe o minério, mire na fornalha e use **E** para fundir uma unidade. O carvão sai automaticamente do inventário. Use **E** de novo para recolher a barra. Cobre e estanho gastam um carvão por barra, ferro gasta dois e titânio gasta três.
- O [catálogo](../scripts/items/item_catalog.gd) define durabilidade e força. Machados e picaretas de pedra, cobre, estanho, ferro e titânio duram 60, 120, 180, 270 e 420 acertos, respectivamente. Ferro e titânio retiram dois e três pontos de resistência por golpe de coleta. O dano de combate depende do tipo de ferramenta. O martelo de cobre serve para golpear e construir. A [fila de desgaste](../scripts/items/tool_wear.gd) mantém cada exemplar separado ao mover pilhas entre inventário e baú. A vara gasta um uso por captura, o remo por remada e as armas por impacto válido.
- O aviso **↑ SUBA** compara o oxigênio restante com o tempo estimado de subida vertical e quatro segundos de margem. Considere o caminho de saída em cavernas.
- O [áudio do mundo](../scripts/world/sea_audio.gd) atenua o ambiente durante o mergulho. Os sons direcionais acompanham a origem dos impactos e das investidas. As opções gerais separam o volume da partida do menu e permitem desligar a vibração da câmera.
- O relógio acompanha o pulso esquerdo e lê `DayNightCycle.time_of_day`. A bússola ocupa um slot comum. A rosa dos ventos usa a orientação horizontal do personagem com norte em −Z e leste em +X.
- Os itens e as receitas usam chaves do catálogo. Ao adicionar um item, registre o ícone, o nome e a descrição no catálogo. Para uma receita, registre as chaves e quantidades dos ingredientes no mesmo arquivo.
- `inventory` registra as quantidades totais. Depois de descontar os ingredientes, a fabricação usa `_credit_pickup()` para atribuir o atalho na primeira vaga livre, como na coleta, e a aba Inventário omite as pilhas já visíveis na barra. O menu de baú permite transferir todas as pilhas.
- O grupo `loot_container` exige uma colisão direta do `InteractionRay` a até `CONTAINER_REACH` da câmera. Confira tanto a mira quanto a ação de abrir e transferir. O baú do naufrágio permanece acessível sob a água.
- A movimentação de itens entre inventário e baú usa a quantidade que o destino aceita. A capacidade é medida em unidades. O baú inicial usa a mesma lógica de armazenamento do baú fabricado e tem uma cena derivada própria para o visual e a capacidade.
- O tubarão-branco veio do Tripo Studio com 6.043 triângulos. O GLB usa textura embutida e mede cerca de 4,60 m, com o focinho em −Z. O material de cada instância anima a cauda, as nadadeiras e a mandíbula.
- O modelo do baú inicial veio do Tripo Studio. O [GLB incluído](../assets/models/raft/starter_nautical_chest.glb) foi convertido para um formato importável pela versão da Godot usada no projeto.

### Braços em primeira pessoa

O [modelo do Blender 2.79](../assets/models/player/castaway_arms.glb) contém o braço esquerdo em metros, com a origem no pulso. A mão direita usa a mesma malha espelhada e um esqueleto independente. Cada braço tem 19 ossos e 6.986 triângulos, incluindo a manga. Ao reexportar, preserve os pesos da pele, as cores por vértice, os UVs e a hierarquia `Armature/Skeleton3D/Forearm` importada no Godot. Os nomes `Shirt` e `Cuff` identificam as duas partes da manga.

O [controle das mãos](../scripts/player/hand_meshes.gd) distribui a rotação pelo antebraço e pelo punho. O movimento dos itens continua nos nós da cena do jogador. Para ajustar a pegada, use `GRIP_OFFSET` no espaço da palma. A dobra de cada dedo usa três articulações. Confira a posição dos polegares no [nado](imagens/nado.jpg), o [apoio na borda da jangada](imagens/embarque.jpg), a [remada](imagens/remada.jpg), a [pilotagem](imagens/pilotagem.jpg) e a [leitura do relógio](imagens/navegacao.jpg).

### Salvamento da viagem

O menu principal e a pausa usam a mesma cena de opções. O jogo grava som e vídeo em `user://opcoes.cfg` ao fechar as opções e os atalhos em `user://controles.cfg`. Viagens antigas fornecem as preferências de vídeo enquanto não houver um perfil geral. Preserve a grafia original de `application/config/name` até migrar a pasta de dados, pois ela determina onde a Godot procura os arquivos do jogador.

[VoyageSlots](../scripts/world/voyage_slots.gd) administra as pastas `user://viagens/01/` a `user://viagens/04/`. O identificador zero representa uma partida ainda sem vaga. [VoyageFlow](../scripts/world/voyage_flow.gd) passa a vaga escolhida para o mundo ao carregar. Uma partida nova só recebe vaga após gravar com sucesso. Os testes instanciam `Slots.new(pasta_temporaria)` e passam o diretório isolado para cada cena.

O [controle do arquivo](../scripts/world/voyage_file.gd) verifica a versão e o SHA-256 do conteúdo, relê o arquivo temporário e mantém a gravação anterior de cada viagem em `viagem.json.bak`. O campo opcional `elapsed` registra o tempo jogado em segundos e `saved_at` ordena as partidas. Quando encontra o formato antigo em `user://viagem.json`, o jogo copia o arquivo e a reserva disponível para a primeira pasta, verificando os arquivos antes de concluir a importação. Abra **Projeto → Abrir pasta de dados do usuário** no editor para localizar os arquivos.

Quando o jogador confirma a substituição de uma viagem, o jogo valida a nova gravação em uma pasta separada antes de trocar as pastas. Se o jogo fechar durante a troca, a próxima consulta recupera a pasta anterior quando a definitiva estiver ausente. A reserva da viagem descartada não passa para a nova.

O mundo conta 300 segundos de jogo ativo entre gravações. A morte e a pausa suspendem o contador e o embarque adia a gravação. O [indicador de salvamento](../scripts/ui/save_spinner.gd) aparece por 1,35 s após uma gravação bem-sucedida. Em caso de erro de escrita, o jogo avisa e tenta novamente em 30 s. O [Diário de bordo](../scenes/ui/voyage_picker.tscn) apresenta as viagens no menu principal e pede confirmação na pausa quando falta uma vaga.

O formato 11 registra o porte da embarcação. Viagens anteriores mantêm a jangada original, inclusive quando ela já tem mais de quatro extensões. O formato 10 mantém a carteira antiga como saldo protegido e grava as moedas físicas, bolsas no mundo, tripulações, cargas e tempos de reaparecimento. O formato 9 grava o saldo de Ouro de cada viagem. Arquivos anteriores carregam com saldo zero. O formato 8 grava a vida de cada extensão da jangada e salva os módulos em ordem de apoio. Extensões de viagens antigas começam com 100 PV. O formato 7 preserva o estado da mobília durante o transporte e o armazenamento. Viagens anteriores começam com as pilhas de móveis sem carga adicional. O formato 6 inclui a mobília de cada fundação com orientação, carga, desgaste e tempo de preparo. O formato 5 grava as bases de cada viagem com posição, orientação, material, vida restante e abertura das portas. Viagens anteriores começam sem construções. O formato 4 preserva o desgaste individual das ferramentas, a carga da fornalha e o tempo restante de fundição, além do estado das jazidas e da geração da viagem. Ferramentas de arquivos antigos começam com a durabilidade cheia. Ao carregar os formatos 1 e 2, as garrafas passam a cantis com o mesmo conteúdo no inventário, na barra, nos baús e no destilador. O formato 2 conserva sua semente e o formato 1 usa a semente zero. Ambos mantêm a geografia anterior. Uma versão de arquivo ou geração mais nova bloqueia a retomada pela reserva e a gravação normal nessa vaga. A lança em voo conserva ponta, velocidade e tempo de voo. O projeto do destilador, o conteúdo da fogueira e o tempo de chuva também acompanham a viagem.

O [estado da viagem](../scripts/world/voyage_state.gd) é aplicado em uma nova instância de `main_world.tscn`. O terreno restaura os registros alterados antes de gerar colisões ao redor da posição salva. A vegetação silvestre usa identificadores da geração determinística. Mudanças na ordem de geração ou nos caminhos dos baús fixos exigem uma migração de versão. A carta comprime páginas de duas componentes por célula. Cardumes e efeitos transitórios são recriados.

### Carta náutica

O [registro de exploração](../scripts/world/chart_log.gd) amostra o terreno em passos de 2 m, num raio de 13 células em torno do jogador. A carga de uma ilha e o salto ao renascer deixam as regiões intermediárias em branco. As páginas de 64 × 64 células guardam relevo e cobertura em canais distintos e duram uma partida. A origem de cada página usa divisão com arredondamento para baixo, inclusive em coordenadas negativas.

A [interface](../scripts/ui/sea_chart.gd) atualiza a textura de 512 × 512 amostras quando há novas descobertas ou troca de página central com a carta aberta. O [shader](../shaders/sea_chart.gdshader) pinta a profundidade, a linha da costa e o relevo sobre o papel. Ao testar, navegue com a carta fechada, abra com **M**, marque um ponto, aproxime com a roda e volte ao personagem com **Espaço**. Confira o indicador de rumo com e sem bússola na mochila.

### Equipamentos e jangada

**Direção de arte.** A jangada é improvisada com restos de um naufrágio. Use tábuas com veios visíveis, ferragens reaproveitadas, cordas, fibras e lona sem pintura. O desgaste deve acompanhar o uso de cada peça. Preserve a cor natural de alimentos e materiais novos. Use a rosa dos ventos apenas na carta e no mostrador da bússola. A vela usa o mesmo [tecido](../shaders/canvas.gdshaderinc) rasgado, recolhido ou aberto.

O [convés](../scripts/structures/raft_details.gd) inicial usa uma malha de 4,2 m de lado com pontas quebradas ao longo dos veios. As extensões de 2,1 m têm cortes mais regulares. As colisões são planas para que o jogador atravesse as juntas. Ao alterar `TILE_SIZE`, confira as colisões da cena, os encaixes da cama, as amarras e a posição do leme.

O [timão](../scenes/structures/raft_helm.tscn) fica a boreste, com espaço para o piloto na direção +Z da roda. O leme continua no centro da popa. Reserve a área de giro da cana do leme e o posto do piloto ao validar construções. Teste a visão da proa com a vela aberta, as mãos na roda, a bússola e o relógio. O [teste do estaleiro](../tests/test_nautical_art.gd) confere a instalação, o acesso ao posto, a orientação da roda e o alinhamento do machado com a mira no quadro do corte.

As bibliotecas [castaway_kit](../assets/models/raft/castaway_kit.glb), [raft_fittings](../assets/models/raft/raft_fittings.glb) e [stores](../assets/models/raft/stores.glb) vêm do Blender 2.79. Ao reexportar, mantenha metros, nomes, origens locais, cores de vértice e coordenadas UV. O canal U indica o acabamento em [nautical.gdshader](../shaders/nautical.gdshader). O [carregador](../scripts/items/nautical_art.gd) compartilha as malhas e ignora a disposição das peças na bancada de edição. Os 24 ícones em [assets/ui/items](../assets/ui/items) são PNGs de 128 × 128 gerados previamente no Godot.

O [convés](../scripts/structures/raft_details.gd) usa tábuas procedurais. Ao instalar um módulo, [shipwreck_raft.gd](../scripts/structures/shipwreck_raft.gd) recalcula as quatro bordas afetadas. A chave `2 * célula + direção` é igual nos dois lados da emenda. A [prévia](../scripts/structures/placement_preview.gd) aplica um material próprio sem modificar a malha compartilhada.

O baú fabricado usa as peças `Locker`, `Cover` e `Clasp`. O modelo [Mariner](../assets/models/raft/mariner_chest.glb) é exclusivo da [comparação](../scenes/structures/chest_comparison.tscn) executada com **F6**. A cena conserva a escala e a orientação do baú original de 25 unidades e conta os triângulos do nível de maior detalhe.

### Peixes e vegetação

O jogo usa os modelos do Blender 2.79 para Recife, Leque e Prateado e o [modelo do Sculta](../assets/models/sculta/fish/angler.sculta) para o Lanterna. Os arquivos de edição `.blend` ficam fora do projeto. Para rever os peixes procedurais no oceano, desmarque `Use Blender Model` no nó raiz de [`fish.tscn`](../scenes/creatures/fish.tscn). A espécie, a coleta e o movimento usam a mesma lógica nas duas versões.

| Espécie | Triângulos no detalhe máximo |
| --- | ---: |
| [Peixe-recife](../assets/models/creatures/reef_fish.glb) | 2.676 |
| [Peixe-leque](../assets/models/creatures/fan_fish.glb) | 2.796 |
| [Peixe-prateado](../assets/models/creatures/silver_fish.glb) | 2.832 |
| [Peixe-lanterna](../assets/models/sculta/fish/angler.glb) | 8.144 |

Abra [`anglerfish_comparison.tscn`](../scenes/creatures/anglerfish_comparison.tscn) e pressione **F6**. Selecione a espécie com **← / →**. **1** e **2** isolam o original procedural e o modelo usado na partida, respectivamente. **3** compara os dois na mesma escala. **4** mostra a [galeria](imagens/galeria-peixes.jpg) com escala ajustada por espécie. Arraste para girar e use a roda para ajustar o zoom. **Espaço** pausa o nado, **L** alterna a luz e **R** restaura a vista.

Ao reexportar os peixes, use metros, aponte o focinho para −Z e mantenha os pivôs de `Body`, `TailPivot`, `Fin_L` e `Fin_R`. No peixe-lanterna, preserve também `Lure` e o marcador `Glow` no bulbo. As cores vêm dos vértices e o canal U identifica as partes do corpo para os shaders. A luz da isca perde intensidade entre 5 e 8 m da câmera.

Cada espécie compartilha malhas e material durante o nado. O item de inventário usa o peixe-recife para todas as capturas. Cada fogueira controla o parâmetro `roast` de [`fish_scales.gdshader`](../shaders/fish_scales.gdshader) em uma cópia do material para dourar o peixe ao longo dos cinco segundos de preparo.

A biblioteca das ilhas guarda as árvores `Palm`, `Banana`, `Apple` e `Canopy`. Cada uma tem uma versão simplificada com sufixo `Far`. O Godot usa as coordenadas locais das malhas e seleciona o nível de detalhe pelo tamanho projetado na tela. Preserve a origem na base do tronco e confira a posição dos frutos ao editar as copas. As moitas de grama usam instâncias e [movimento pelo vento](../shaders/island_grass.gdshader).

## Roteiro de teste manual

1. **Partida e retorno à jangada.** Inicie com **F5**, escolha **Novo jogo**, colete madeira flutuante, entre na água e nade em direção a uma borda livre. A subida deve disparar perto do convés.
2. **Navegação.** Com o remo equipado, reme por cada lateral e dê ré. Repare o mastro com 8 madeiras e confirme que **E** alterna a vela após o conserto.
3. **Baús.** Abra o baú inicial e confirme o limite de 25 unidades. Arraste e dê dois cliques nos dois sentidos. Com o baú quase cheio, tente depositar uma pilha maior que o espaço disponível.
4. **Ilhas e machado.** Desembarque, colete fibras e pedra e fabrique o machado. Corte uma árvore, afaste-se e volte. O toco deve continuar no lugar. Quebre o baú inicial com itens guardados e confira a devolução ao inventário.
5. **Mergulho.** Visite uma área rasa, o naufrágio e uma área profunda. Confira a profundidade no HUD, a colisão do fundo e a distribuição de corais e peixes.
6. **Picareta e terreno.** Fabrique a picareta com 3 madeiras, 2 fibras e 2 pedras. Visite uma ilha maior e observe a transição da praia para a floresta. Mine rochas de tamanhos diferentes e confira se elas encolhem a cada golpe, mantêm o progresso após o trecho recarregar e rendem mais quando são maiores.
7. **Sobrevivência na jangada.** Encaixe um módulo à borda, atravesse a junção e confira a remada e o embarque pela nova borda. Instale a cama e a fogueira. Durma à noite e prepare um peixe com a fogueira acesa por faíscas.
8. **Combate.** Equipe a adaga e a lança. Confira que a adaga causa mais dano e que a lança acerta mais longe. Arremesse a lança e recolha o mesmo item depois que parar. Abata um tubarão, recolha as postas com **E** e asse uma delas. Verifique a aura e a barra ao mirar em um Apex.
9. **Navegação e pesca.** Segure **T** de dia e à noite. Pegue a bússola de um baú de náufrago e confira se o norte permanece fixo no mundo enquanto gira a câmera e mergulha. Equipe a vara e tente lançar contra o piso e depois em água livre. Confira a boia, a fisgada e a entrega de um único peixe.
10. **Gráficos.** Compare os três modos em Esc → Opções. Confira a nitidez dos textos, as sombras no convés e a transição da superfície para o mergulho.
