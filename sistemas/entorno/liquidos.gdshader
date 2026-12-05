shader_type canvas_item;

// Lava y agua animadas (P80, punto 6 de la sección 7; sección 13).
// Va en la capa Liquidos de cada mapa (la pone el constructor) y toca solo las
// piezas de lava y agua del atlas de mazmorra (filas 0-15, iguales en todos
// los tilesets). Reconoce cada pieza por su sitio en el atlas.
//  - Ondas: crestas de 1 y 2 píxeles que recorren la superficie y, en el
//    agua, el cuerpo que ondula de lado un píxel, por franjas.
//  - Lava: un brillo que late y viaja por el lago, en tres escalones de color.
//  - Agua: el reflejo de lo que hay encima, que se apaga con la hondura, y
//    destellos sueltos que se mueven despacio.
// Todo se calcula por píxel del juego (480x270) y en píxeles enteros, también
// con la ventana escalada: nada más fino que el pixel art.
// El cuerpo de cada lago tiene una pieza de hondo en todos los mapas: en uno
// más hondo, el reflejo se repetiría en cada fila de piezas.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;

uniform float tile_size = 16.0;
// Godot dibuja las piezas desde un atlas propio con un borde de un píxel
// alrededor de cada una (use_texture_padding, activo por defecto).
uniform float tile_padding = 1.0;
// Primer cuadro de la superficie de cada líquido en el atlas; el cuerpo está
// en la fila de abajo y los cuadros de la animación, a la derecha.
uniform vec2 lava_surface_tile = vec2(12.0, 8.0);
uniform vec2 water_surface_tile = vec2(0.0, 11.0);
uniform float frame_count = 4.0;

group_uniforms Ondas;
// Distancia entre crestas, en píxeles del mundo.
uniform float wave_length = 40.0;
// Velocidad de las crestas en el agua (radianes por segundo); la lava va a
// lava_speed_factor de esta.
uniform float wave_speed = 2.4;
// Ondulación del cuerpo del agua: franjas de unas filas que se corren un
// píxel a un lado o al otro (la lava es espesa y no ondula).
uniform float wobble_speed = 1.8;
uniform float wobble_rows = 5.0;
uniform float lava_speed_factor = 0.45;

group_uniforms Lava;
uniform vec4 lava_light_1 : source_color = vec4(1.0, 0.804, 0.522, 1.0);
uniform vec4 lava_light_2 : source_color = vec4(1.0, 0.910, 0.659, 1.0);
uniform vec4 lava_dark_1 : source_color = vec4(1.0, 0.290, 0.031, 1.0);
uniform vec4 lava_dark_2 : source_color = vec4(1.0, 0.420, 0.078, 1.0);
// El latido: lo que tarda en volver (radianes por segundo) y lo largo de
// cada pulso al recorrer el lago (píxeles).
uniform float lava_pulse_speed = 1.5;
uniform float lava_pulse_length = 96.0;

group_uniforms Agua;
uniform float reflection_strength : hint_range(0.0, 1.0) = 0.45;
// Filas del cuerpo, desde arriba, en las que se ve el reflejo.
uniform float reflection_depth = 9.0;
uniform vec4 glint_color : source_color = vec4(0.369, 0.643, 0.718, 1.0);
// Parte de las celdas de destello encendidas (0 = ninguna).
uniform float glint_amount : hint_range(0.0, 0.5) = 0.12;

const vec3 LAVA_LIGHT_0 = vec3(1.0, 0.718, 0.439);
const vec3 WATER_SURFACE = vec3(0.216, 0.569, 0.537);

varying vec2 world_pos;
varying vec4 vertex_color;


void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vertex_color = COLOR;
}


// 0 si la pieza no es de este líquido, 1 si es su superficie, 2 si su cuerpo.
float liquid_piece(vec2 tile, vec2 surface) {
	if (tile.x < surface.x || tile.x >= surface.x + frame_count) {
		return 0.0;
	}
	return tile.y == surface.y ? 1.0 : (tile.y == surface.y + 1.0 ? 2.0 : 0.0);
}


float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


// Dónde leer un píxel de la pieza sin salirse de ella: de lado da la vuelta
// (las piezas casan consigo mismas); por arriba y por abajo no hay nada
// (devuelve una UV negativa). TEXTURE no se puede pasar a una función: la
// lectura la hace quien llama.
vec2 tile_uv(vec2 px_size, vec2 origin, vec2 local) {
	if (local.y < 0.0 || local.y >= tile_size) {
		return vec2(-1.0);
	}
	local.x = mod(local.x, tile_size);
	return (origin + tile_padding + local + 0.5) * px_size;
}


// -1, 0 o 1 según la onda pase de los umbrales: un píxel entero.
float step3(float wave, float threshold) {
	return wave > threshold ? 1.0 : (wave < -threshold ? -1.0 : 0.0);
}


// Cuánto se corre de lado este píxel del cuerpo del agua: -1, 0 o 1.
float water_wobble(vec2 wp) {
	return step3(sin(wp.y / wobble_rows * TAU * 0.5 - TIME * wobble_speed + wp.x * 0.05), 0.6);
}


void fragment() {
	// Las derivadas, antes de cualquier condición.
	vec2 world_per_screen = vec2(dFdx(world_pos.x), dFdy(world_pos.y));
	vec2 px_size = TEXTURE_PIXEL_SIZE;
	vec2 atlas_px = floor(UV / px_size);
	float stride = tile_size + 2.0 * tile_padding;
	vec2 origin = floor(atlas_px / stride) * stride;
	vec2 local = atlas_px - origin - tile_padding;
	vec2 wp = floor(world_pos);

	// Qué pieza es: la superficie (chapoteo o llamas) o el cuerpo.
	vec2 tile = origin / stride;
	float lava_piece = liquid_piece(tile, lava_surface_tile);
	float water_piece = liquid_piece(tile, water_surface_tile);
	bool is_lava = lava_piece > 0.0;
	bool is_water = water_piece > 0.0;
	bool is_surface = lava_piece == 1.0 || water_piece == 1.0;

	// Otra pieza en esta capa: tal cual (COLOR ya trae la textura).
	if (is_lava || is_water) {
		float speed = is_lava ? lava_speed_factor : 1.0;
		vec4 c;
		if (is_surface) {
			// Crestas: la superficie sube 1 o 2 píxeles al pasar la onda.
			float wave = sin(wp.x / wave_length * TAU - TIME * wave_speed * speed)
				+ 0.35 * sin(wp.x / (wave_length * 0.37) * TAU + TIME * wave_speed * speed * 0.6);
			float rise = wave > 1.0 ? 2.0 : (wave > 0.45 ? 1.0 : 0.0);
			vec2 uv = tile_uv(px_size, origin, local + vec2(0.0, rise));
			c = uv.x < 0.0 ? vec4(0.0) : texture(TEXTURE, uv);
			// Lo que sube por debajo de la pieza es el borde del líquido.
			if (local.y >= tile_size - rise && c.a < 0.5) {
				c = vec4(is_lava ? LAVA_LIGHT_0 : WATER_SURFACE, 1.0);
			}
		} else if (is_water) {
			c = texture(TEXTURE, tile_uv(px_size, origin, local + vec2(water_wobble(wp), 0.0)));
		} else {
			c = texture(TEXTURE, tile_uv(px_size, origin, local));
		}

		if (c.a > 0.5 && is_lava) {
			// El latido: un pulso que recorre el lago y otro lento que respira.
			float pulse = 0.7 * sin(TIME * lava_pulse_speed - wp.x / lava_pulse_length * TAU + wp.y * 0.12)
				+ 0.3 * sin(TIME * 0.8);
			float level = pulse > 0.55 ? 2.0 : (pulse > 0.0 ? 1.0 : 0.0);
			bool light = c.g > 0.5;
			if (level == 2.0) {
				c.rgb = light ? lava_light_2.rgb : lava_dark_2.rgb;
			} else if (level == 1.0) {
				c.rgb = light ? lava_light_1.rgb : lava_dark_1.rgb;
			}
		} else if (c.a > 0.5 && is_water && !is_surface) {
			// Destellos: rayas de 3 píxeles que se deslizan y se encienden a ratos.
			float cell = floor((wp.x + TIME * 4.0) / 3.0);
			float blink = floor(TIME * 0.9 + hash(vec2(cell, 7.0)) * 4.0);
			if ((local.y == 1.0 || local.y == 4.0)
					&& hash(vec2(cell, local.y + blink * 13.0)) < glint_amount) {
				c.rgb = glint_color.rgb;
			} else if (local.y < reflection_depth && reflection_strength > 0.0) {
				// El reflejo: el píxel del mundo a la misma distancia por encima de
				// la línea del agua, con la misma ondulación que el cuerpo.
				vec2 offset = vec2(water_wobble(wp), -(2.0 * local.y + 1.0));
				vec2 center = wp + 0.5 - world_pos;
				vec2 uv_per_px = SCREEN_PIXEL_SIZE / abs(world_per_screen);
				vec2 mirrored = SCREEN_UV + (center + offset) * uv_per_px;
				vec3 seen = texture(screen_texture, clamp(mirrored, vec2(0.0), vec2(1.0))).rgb;
				seen = floor(seen * 8.0) / 8.0;
				// Más fuerte arriba, en tres escalones; solo aclara.
				float fade = ceil((1.0 - local.y / reflection_depth) * 3.0) / 3.0;
				c.rgb = mix(c.rgb, max(c.rgb, seen * 1.4), reflection_strength * fade);
			}
		}
		COLOR = c * vertex_color;
	}
}
