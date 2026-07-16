# Plan: Minas del Olvido → look vivo estilo capturas RECURSOS

Referencia: 22 capturas en `C:\Users\wilia\Desktop\RECURSOS` (Terraria).  
Objetivo: mundo **bonito, colorido y vivo** — no clonar assets de Re-Logic.

---

## Qué muestran las capturas (síntesis)

### UI (constante en casi todas)
- **Hotbar superior izquierda** (10 slots, selección amarilla, iconos + cantidad)
- **Corazones** arriba derecha (filas de 10)
- **Estrellas de maná** columna derecha
- Buffs / mini-retrato de mascota a la izquierda
- Cursor de combate, daño flotante naranja/rojo

### Superficie “viva”
- Cielo azul profundo + nubes + sol/luna + estrellas de noche
- **Parallax** de montañas y pinos lejanos
- Hierba en bordes, árboles densos, flora
- Biomas muy distintos:
  - **Bosque** día/noche
  - **Jungla** (enredaderas, slimy, oscuro-azul)
  - **Desierto** (arena, cactus, sol fuerte)
  - **Nieve** (hielo, muñecos, pinos nevados)
  - **Bendición/Hallow** (arcoíris, árboles rosa/rojo, unicornio, partículas)
- Animales / enemigos con **nombre + barra de vida**

### Cuevas “vivas” (no negro plano)
- **Paredes de fondo** (pattern de ladrillo/roca) que se ven tenues
- Oscuridad con **pozos de luz** (antorchas, cristales, bioluminiscencia)
- Biomas subterráneos:
  - Roca gris clásica
  - **Cristales azules** (champiñones gigantes)
  - **Corrupción púrpura**
  - **Jungla subterránea** (verde neón, lianas, agua)
  - **Inframundo** (lava roja, fondo roto)

### Bases
- Casas multi-piso, **muebles**, antorchas/candelabros
- NPCs, cofres, plataformas, paredes de fondo
- Puentes de madera / skybridge

### Combate
- Proyectiles con trail, partículas de chispas
- Números de daño, drops flotantes de monedas/items
- Jefes / combates grandes con mucho FX

---

## Gap actual (Minas del Olvido)

| Área | Ahora | Meta (capturas) |
|------|--------|------------------|
| UI | Paneles laterales + hotbar construir | Hotbar 10 slots Terraria + corazones |
| Cielo | Parcial | Día/noche + sol/luna/estrellas/nubes |
| Superficie | Árboles OK, poco “aire” | Parallax rico, hierba, fauna, partículas |
| Cuevas | Oscuras, a veces vacías | Paredes de fondo + biomas con color |
| Combate | Básico | Nombres, barras, más partículas |
| Construcción | Bloques/plataformas | Muros de fondo + muebles simples |
| “Vida” | Poca | Critters, drops, FX constante |

---

## Fases de trabajo

### FASE 1 — “Se ve vivo al instante”  ← **EN CURSO**
Prioridad máxima de belleza percibida.
1. **HUD Terraria-like**: hotbar 10 slots (herramientas + bloques + antorcha), corazones, maná simple
2. **Ciclo día/noche**: tinte de cielo, sol/luna, estrellas
3. **Parallax mejorado**: montañas + nubes animadas + pinos lejanos
4. **Partículas ambientales**: polvo, polen, nieve, ceniza por bioma
5. **Paredes de fondo en cuevas**: patrón procedural (no negro vacío)
6. **Bordes de hierba / lianas** más densos en superficie

### FASE 2 — Biomas con personalidad ✅ HECHA
1. ✅ Cielos más saturados por bioma
2. ✅ Props densos + cactus (desierto) + muñecos de nieve
3. ✅ Bioma cristalino subterráneo (nieve/costa)
4. ✅ Jungla subterránea neón (lianas + luces)
5. ✅ Corrupción púrpura / inframundo rojo
6. ✅ Fauna: Critter (conejos, aves, slimes, bichos)
7. ✅ Nameplates en todos los enemigos

### FASE 3 — Combate y jugo ✅ HECHA
1. ✅ Nameplates (Fase 2) + daño flotante con pop/crit
2. ✅ Hit sparks, slash con trail, hitstop, embestida
3. ✅ Drops flotantes con icono + monedas al matar
4. ✅ Death burst en enemigos/fauna
5. ✅ Minado: chispas de mineral + burst al romper

### FASE 4 — Construcción y bases ✅ HECHA
1. ✅ Paredes de fondo (madera/piedra/ladrillo/tierra)
2. ✅ Muebles: cama (respawn), silla, mesa, cofre, antorcha de pared
3. ✅ Estaciones colocables: mesa, horno, yunque, alquimia, forja
4. ✅ Crafteo con estaciones cercanas o en inventario
5. ✅ Quitar muebles/paredes con click izq. en aire

### FASE 5 — Contenido de progresión ✅ HECHA
1. ✅ Loot del mundo: cristales de vida, cofres, jarrones
2. ✅ Enemigos: murciélago, slimes (verde/hielo/corrupto/lava), corruptor
3. ✅ NPC Guía/Mercader con tips y trueques
4. ✅ Items: cristal_vida [G], espejo [R], gancho [F], botas Hermes, nube, herradura
5. ✅ Meteorito + ores ya existían; progresión de capas reforzada

---

## Principios de implementación
- **Inspiración**, no copia de sprites de Terraria
- Usar atlas actual + generación procedural de tiles
- Mantener GL Compatibility
- Cambios incrementales jugables tras cada fase
- No romper SubViewport de iluminación

---

## Orden de commits lógicos
1. `visual: HUD + día/noche + partículas`
2. `world: paredes de fondo en cuevas + hierba`
3. `biome: identidad de color + fauna`
4. `combat: nameplates + FX`
5. `build: walls + furniture basics`
