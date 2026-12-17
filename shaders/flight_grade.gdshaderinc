// Published once by EndlessLook. x is the share of colour lost in moonlight,
// yzw is the moonlit grey. Outside flight all four components are zero.
global uniform vec4 zs_flight_grade;

vec3 zs_flight_tint(vec3 pigment) {
	float grey = dot(pigment, vec3(0.2126, 0.7152, 0.0722));
	return mix(pigment, grey * zs_flight_grade.yzw, zs_flight_grade.x);
}
