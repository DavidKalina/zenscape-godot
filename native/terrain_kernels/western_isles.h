// Mirrors the Western Isles surface for the plane and the streaming workers.
// Bump version() and the CoastIsles check when the formulas change. The
// script supplies the section tables, sites, reef locations and noise seeds.
#pragma once
#include "land_field.h"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/rect2.hpp>

namespace zswestern {
using zsland::absf;
using zsland::clampf;
using zsland::FNL;
using zsland::INF;
using zsland::lerpf;
using zsland::maxf;
using zsland::minf;
using zsland::smoothstep;
using zsland::TAU;
using zsland::V2;

struct Site {
	double x, z, c, s, radius;
	bool meadow;
};

struct Surface {
	godot::PackedVector3Array shore;
	godot::Vector3 cave;
	std::vector<std::vector<godot::Vector4>> bands;
	std::vector<godot::Vector4> skerries, reefs, coast_rocks, meadow_reefs, north_rocks, south_rocks;
	std::vector<godot::Vector3> crofts;
	std::vector<Site> sites;
	godot::Rect2 box;
	V2 CENTRE, HEAD, RUN, CREST;
	double LANDING = 0, FALL_S = 0, FALL_U = 0, FALL_HEIGHT = 0, sea_y = 0;
	bool terraces = false;
	FNL ridge_noise, strand_noise;
	double noise(double x, double z) const { return ridge_noise.GetNoise(float(x), float(z)); }
	double wind(double x, double z) const { return strand_noise.GetNoise(float(x), float(z)); }
	// Same low 32 bits as CoastIsles._n, including negative cells.
	static double hash(uint32_t k) {
		k = (k ^ (k >> 13)) * 1274126177u;
		return (k ^ (k >> 16)) & 65535u;
	}
	static double _n(double x, double z) {
		const double ix = std::floor(x), iz = std::floor(z);
		const double fx = x - ix, fz = z - iz;
		const double ux = fx * fx * (3.0 - 2.0 * fx), uz = fz * fz * (3.0 - 2.0 * fz);
		constexpr uint32_t dx = 374761393u, dz = 668265263u;
		const uint32_t k = uint32_t(int64_t(ix)) * dx + uint32_t(int64_t(iz)) * dz;
		return lerpf(lerpf(hash(k), hash(k + dx), ux), lerpf(hash(k + dz), hash(k + dz + dx), ux), uz) / 65535.0;
	}

	// western_isles.gd

	double _chain(double x, double z, double broad, double fold, double fine) const {
		double shore = -120.0;
		for (const auto &head : bands[int(z * 0.01)]) {
			double v = z - head.y;
			double u = x - head.x + 0.32 * v + 48.0 * broad;
			double r = V2(u / head.z, v / head.w).length();
			shore = maxf(shore, (1.0 - r) * minf(head.z, head.w));
		}
		return shore + 26.0 * broad + 23.0 * fold + 5.0 * fine;
	}

	V2 ridge(double x, double z) const {
		if (x < 650.0 || x > 3890.0 || z < 390.0 || z > 7320.0) return V2(-INF, 0);
		double at = clampf((z - 480.0) * 0.25, 0.0, shore.size() - 1.001);
		auto edges = shore[int(at)].lerp(shore[int(at) + 1], at - std::floor(at));
		double west = x - edges.x;
		double east = edges.y - x;
		double raw = minf(minf(west, east), minf(z - 500.0, 6180.0 - z));
		if (z > 6070.0 && z < 7310.0 && x > 1800.0 && x < 3110.0) {
			auto tide = this->tide(x, z);
			if (raw < -180.0) return tide;
			auto land = _spine(x, z, west, east, raw, edges.z);
			return tide.x > land.x ? tide : land;
		}
		if (raw < -180.0) return _outliers(x, z);
		return _spine(x, z, west, east, raw, edges.z);
	}

	static double _bridge_clearance(double x, double z) {
		double saddle = maxf(absf(x-2832.0),absf(z-1896.0)-218.0);
		double fold = maxf(absf(z-2064.0-0.2255*(x-1734.0)),absf(x-1979.0)-245.0);
		double west = maxf(absf(x-1690.0),absf(z-4469.0)-299.0);
		double split = maxf(absf(z-4184.0)-30.0,absf(x-2004.0)-214.0);
		return smoothstep(18.0,65.0,minf(minf(saddle,fold),minf(west,split)));
	}

	// Fractures cut back into the island, leaving a low apron at the original
	// waterline. A second, oblique set of joints splits the exposed shoulders.
	static V2 cliff_profile(double x, double z, double d, double wall, double h, double grain) {
		double rake = z*0.049+x*0.031+1.4*sin(x*0.023-z*0.017)+0.36*grain;
		double fault = sin(rake)+0.48*sin(2.3*rake+0.8);
		double joint = absf(sin(x*0.087-z*0.067+0.91*sin(rake*1.6)+grain*0.57));
		double split = smoothstep(-0.8,1.0,fault+0.65*joint);
		double setback = 4.0+split*19.0+joint*4.0;
		double ledge = 0.23+0.13*joint+0.14*sin(rake*0.7)+0.065*grain;
		double foot = clampf(d/(wall*0.38+3.0),0.0,1.0);
		double rise = clampf((d-setback)/(wall*0.69+3.0),0.0,1.0);
		double lip = smoothstep(0.68,1.0,rise);
		double crest = (1.0-smoothstep(wall+18.0,wall+72.0,d))*minf(32.0,h*0.3);
		double peak = h+crest*(0.58*fault+0.35*joint-0.34+0.25*grain);
		return V2(h*ledge*foot+(peak-h*ledge)*rise,lip);
	}

	V2 _spine(double x, double z, double west, double east, double raw, double altitude) const {
		// The larger ravines turn obliquely across the coast. Small fractures
		// wander independently, leaving short vertical faces between shelves.
		double broad = noise(x * 0.0028 + (z - 3000.0) * 0.0014, z * 0.0036);
		double fold = noise(x * 0.007 + z * 0.004, z * 0.009);
		double fine = noise(x * 0.043, z * 0.043);
		double edge = broad * 48.0 + fold * 23.0 + fine * 5.0;
		// Keep a continuous seam on the inshore flank of the Split and
		// leave room for the other side of the Strand to descend to sand.
		double split = 1.0 - smoothstep(95.0, 290.0, absf(z - 3860.0));
		double strand = smoothstep(3230.0, 3550.0, z) * (1.0 - smoothstep(4930.0, 5280.0, z));
		double d = raw + edge * (1.0 - 0.77 * (west < east ? split : strand));
		// Keep the seabed continuous through all three mouths. The placed
		// rock shell supplies the daylight opening and the overhanging land.
		double cleft = 0.0;
		if (x < 1740.0 && z > 1010.0 && z < 1710.0) {
			double v = z - 1400.0;
			double u = x - 1500.0;
			double pool = V2(u + 0.17 * v, v * 1.16).length() - 124.0;
			double through = absf(u + 60.0 + 5.0 * sin(v * 0.046)) - lerpf(53.0, 42.0, smoothstep(-136, 60, v));
			double west_gate = maxf(u, absf(v - 26.0 + 4.0 * sin(u * 0.05)) - 43.0);
			double cut = minf(pool, minf(through, west_gate)) + fold * 6.0 + fine * 2.0;
			cleft = (1.0 - smoothstep(18.0, 60.0, cut)) * smoothstep(-390.0, -339.0, v) * (1.0 - smoothstep(250.0, 307.0, v));
			d = lerpf(d, minf(d, cut), cleft);
		}
		// A short sound exposes the end of the eastern shelf. Two skewed
		// ribs break the water off its foot.
		if (x > 2700.0 && z > 1810.0 && z < 2920.0) {
			double inlet = smoothstep(1810, 2310, z) * (1.0 - smoothstep(2620, 2920, z));
			double front = 3000.0 - 126.0 * smoothstep(2310, 2600, z) + 33.0 * sin(z * 0.023);
			double coast = front - x + 42.0 * broad + 17.0 * fold + 4.0 * fine;
			d = lerpf(d, minf(d, coast), inlet);
			double u = x - 3090.0 + (z - 2410.0) * 0.49;
			double rib = 55.0 - V2(u, (z - 2410.0) * 0.63).length();
			double tip = 32.0 - V2(u - 62.0, (z - 2230.0) * 0.78).length();
			double islet = maxf(rib, tip) + 5.0 * fold + 3.0 * fine;
			if (islet > 0.0 && d < 0.0) {
				double cap = clampf(islet * 0.046, 0, 1);
				return V2((24.0 + 0.18 * islet + 6.0 * broad + 1.1 * fine) * cap * smoothstep(0.0, 18.0, -d), 0.9 * cap);
			}
			d = maxf(d, minf(0.0, islet));
		}
		d = minf(d, _chain(x, z, broad, fold, fine));
		double channel = INF;
		if (absf(z - cave.y) < 155.0 && absf(x - cave.x) < 155.0) {
			auto p = godot::Vector2(x - cave.x, z - cave.y).rotated(cave.z * TAU / 360.0);
			channel = absf(p.x + fold * 3.0 + fine * 1.5) - 41.0 - 5.0 * smoothstep(26.0, 79.0, absf(p.y));
			channel += 90.0 * smoothstep(85.0, 122.0, absf(p.y));
			// A scoured bed below the vault keeps the surf at the mouths.
			d = minf(d, channel + clampf(channel, -11.0, 0.0) * 2.4);
		}
		// The south approach to the Fold. The tide cuts behind the west
		// spur, leaving the double span on the gentler, eastern lip.
		double cove = INF;
		if (z > 2710.0 && z < 3080.0 && x > 2110.0 && x < 2790.0) {
			double v = z - 2856.0;
			double u = x - 2464.0 - 0.31 * v + fold * 12.0;
			cove = V2(u, v * 0.62).length() - 70.0 + fine * 3.0;
			cove += 104.0 * (1.0 - smoothstep(2710.0, 2740.0, z));
			d = minf(d, cove);
		}
		double hollow = 0.0;
		if (z > 2650.0 && z < 3650.0 && x > 2050.0) {
			// A brackish basin in the saddle immediately north of the Strand.
			auto c = V2(x - 2650.0, z - 3120.0);
			double inlet = V2(c.x + 0.42 * c.y, c.y * 1.56).length() - 296.0 + edge * 0.85;
			double throat = absf(c.y - 9.0 * sin(c.x * 0.013)) - 100.0 + fold * 13.0;
			inlet = minf(inlet, maxf(throat, 30.0 - c.x));
			double stack = 27.0 - V2(c.x - 38.0, (c.y - 27.0) * 1.45).length() + fine * 4.5;
			if (stack > 0.0) return V2(14.0 * smoothstep(0.0, 23.0, stack), 0.4);
			inlet = maxf(inlet, stack * 1.7);
			hollow = (1.0 - smoothstep(0.0, 216.0, inlet)) * (1.0 - smoothstep(3150.0, 3290.0, x));
			d = minf(d, inlet);
		}
		// The west cleft opens into the tidal basin. Flare both approaches,
		// leaving two opposing noses of rock in the middle of the turn.
		double gorge = INF;
		if (z > 2730.0 && z < 3510.0 && x < 2630.0) {
			double bend = 82.0 * sin((x - 1300.0) * TAU / 1080.0);
			double mouth = 1.0 - smoothstep(1260.0, 1570.0, x);
			double pool = smoothstep(2140.0, 2540.0, x);
			double axis = 3120.0 + bend * (1.0 - pool);
			double width = 61.0 + 64.0 * mouth + 45.0 * pool + 9.0 * cos((x - 1810.0) * 0.012);
			gorge = absf(z - axis) - width + fold * 10.0 + fine * 4.5;
			d = minf(d, gorge);
		}
		// A broad sound at the southern saddle. Unequal capes shelter the
		// meadow, with a low notch beyond the freestanding arch.
		double sound = INF;
		if (z > 5100.0 && z < 6070.0) {
			double cape = sin((x - 1800.0) * 0.009);
			double north = 5410.0 + 57.0 * cape + edge * 0.7 - 80.0 * smoothstep(2390.0, 2810.0, x);
			double south = 5910.0 + 42.0 * sin(x * 0.013) + edge * 0.5;
			sound = maxf(north - z, z - south);
			d = minf(d, sound);
		}
		if (d <= 0.0) {
			return V2(0.19 * d + 0.43 * minf(0.0, d + 30.0), 0.0);
		}
		double across = smoothstep(0.0, 1.0, west / maxf(1.0, west + east));
		double low = lerpf(25.0, 39.0, strand);
		double base = lerpf(altitude, low, across);
		double furrow = absf(broad + fold * 0.27);
		double h = base + 21.0 * broad + 7.5 * fold + 0.87 * fine + furrow * 11.0;
		double along = x + 0.43 * z + 37.0 * fold;
		if (z < 3080.0) {
			// Broken Crown on the sea rim, stepping down to a grassy pass.
			double crown = V2(x - 1650.0, (z - 1230.0) * 1.08).length();
			double rim_noise = fold * 15.0 + broad * 18.0 + fine * 3.0;
			double shoulder = 1.0 - smoothstep(110.0, 369.0, crown + rim_noise);
			h += 24.0 * shoulder;
			// An almost level landing lawn inside the ring, rolling out
			// into the windward slope beyond its collapsed eastern gate.
			double rough = smoothstep(24.0, 80.0, absf(z - 1230.0));
			double lawn = 164.0 + rough * (0.30 * broad + 0.21 * fold + 0.10 * fine);
			h = lerpf(lawn, h, smoothstep(114.0, 258.0, crown + rim_noise * 0.4));
			if (x > 1750.0) {
				double run = smoothstep(1750.0, 1880.0, x) * (1.0 - smoothstep(1930.0, 2160.0, x));
				double lane = 1.0 - smoothstep(25.0, 112.0, absf(z - 1230.0));
				h = lerpf(h, 150.0 + 3.0 * broad + 1.5 * fold, run * lane);
			}
			if (z > 1400.0) {
				h = _fold(x, z, h, broad, fold, fine);
			}
			// A tilted ridge south of the collapsed roof. The approach is
			// sheltered on one side and open to the Atlantic on the other.
			auto bank = V2(x - 1860.0 + 0.53 * (z - 1490.0), (z - 1490.0) * 1.32);
			double outcrop = 1.0 - smoothstep(0.0, 214.0, bank.length());
			h = lerpf(h, 187.0 + 8.0 * broad + 4.0 * fold + fine, outcrop);
		} else {
			// Three offset scarps, their ends lowered into rolling saddles.
			double prom = 1.0 - smoothstep(100.0, 540.0, absf(z - 3990.0));
			double spur = 1.0 - smoothstep(0.0, 380.0, absf(along - 3840.0));
			h += prom * spur * (62.0 + 26.0 * smoothstep(0.65, 0.77, spur));
			double crest = 1.0 - smoothstep(25.0, 384.0, absf(along - 4140.0));
			h += crest * (48.0 + 45.0 * smoothstep(0.69, 0.88, crest)) * (1.0 - smoothstep(160.0, 650.0, absf(z - 4810.0)));
			double south = 1.0 - smoothstep(22.0, 300.0, absf(x - 2250.0 - (z - 5630.0) * 0.57 + fold * 32.0));
			h += 51.0 * south * (1.0 - smoothstep(140.0, 490.0, absf(z - 5440.0)));
			// A low grassy shoulder disappears into the existing takeoff lawn.
			h = lerpf(h, 39.0 + 7.0 * broad + 2.0 * fold, smoothstep(5860.0, 6060.0, z));
			h = lerpf(h, 29.0 + 0.018 * (3250.0 - x) + 6.0 * fold + 2.0 * broad, strand * smoothstep(2820.0, 3210.0, x));
		}
		h = lerpf(h, 6.0 + fold * 3.0, hollow);
		// Tuck the remaining land on the western gate shoulders under the
		// vault so narrow slivers of the old cliff cannot pierce its turf.
		double toe = V2((x - 1360.0) * 1.52, z - 1380.0).length();
		if (toe < 152.0) {
			h = lerpf(minf(h, 87.0 + fold * 7.0), h, smoothstep(85.0, 152.0, toe));
		}
		double wall = lerpf(31.0, 98.0, across) + 15.0 * broad + 10.0 * fold;
		wall = lerpf(wall, 46.0 + fold * 8.0, split * (1.0 - across));
		wall = lerpf(wall, 31.0, strand * across);
		wall = lerpf(wall, 28.0 + 4.0 * fold, cleft);
		if (channel < 48.0) {
			double bank = 1.0 - smoothstep(8.0, 48.0, channel);
			wall = lerpf(wall, 15.0 + 3.0 * fold, bank);
			h = lerpf(h, minf(h, 57.0 + 7.0 * fold + 2.0 * fine), bank);
		}
		if (cove < 102.0) {
			double lip = 1.0 - smoothstep(16.0, 102.0, cove);
			double west_bank = 1.0 - smoothstep(2360.0, 2440.0, x + fold * 17.0);
			h = lerpf(h, 11.0 + fold * 4.0, lip * (1.0 - west_bank));
			wall = lerpf(wall, lerpf(40.0, 13.0, west_bank), lip);
			double u = x - 2362.0 + 0.21 * (z - 2760.0) + 6.0 * fold + 2.0 * fine;
			double v = z - 2760.0 + 5.0 * fold;
			h += (1.0 - smoothstep(75.0, 102.0, cove)) * maxf(_fin(u, v, 27.0, 54.0, 42.0), _fin(u + 17.0, v - 46.0, 25.0, 40.0, 37.0));
		}
		if (gorge < 165.0) {
			double bluff = (1.0 - smoothstep(32.0, 165.0, gorge)) * (1.0 - smoothstep(2080.0, 2410.0, x));
			h += bluff * (25.0 + 14.0 * broad + 9.0 * fold);
			wall = lerpf(wall, 16.0 + 4.0 * fold, bluff);
		}
		if (sound < 250.0) {
			double notch = (1.0 - smoothstep(20.0, 150.0, absf(x - 2130.0 + 18.0 * fold)));
			notch *= 1.0 - smoothstep(55.0, 250.0, sound);
			h = lerpf(h, 9.0 + fold * 3.0 + 0.15 * sound, notch);
			wall = lerpf(wall, 82.0, notch);
		}
		double rim = clampf(d / wall, 0.0, 1.0);
		double meadow = smoothstep(0.58, 1.0, rim);
		double shelves = 0.0;
		// Successive slips expose shelves under the western cliff. Their
		// inshore scarps run out gradually before the cut through the Split.
		if (west < 196.0 && z < 5990.0 && west < east) {
			double reach = smoothstep(0.1, 0.68, sin(z * 0.0107 + x * 0.0041) + 0.62 * broad);
			reach *= smoothstep(290.0, 640.0, absf(z - 3860.0)) * (1.0 - smoothstep(5800.0, 5990.0, z));
			reach *= smoothstep(80.0, 220.0, east - west) * (1.0 - cleft);
			double ledge = maxf(28.0, 65.0 + fold * 19.0 + broad * 27.0);
			double slip = 0.44 + 0.08 * broad;
			// A second set of staggered terraces catches the light on the
			// long south-facing sweep. Leave coves between the shelves.
			if (z > 4490.0 && z < 5780.0) {
				double band = smoothstep(4490.0, 4630.0, z) * (1.0 - smoothstep(5620.0, 5780.0, z));
				double bench = smoothstep(-0.45, 0.48, cos(z * 0.031 + 2.1 * broad) + fold);
				reach = maxf(reach, band * bench);
				ledge += band * (23.0 * bench + 12.0 * fine);
				slip += band * (0.13 * sin(z * 0.043) + 0.09 * fold);
			}
			double lower = clampf(d / 20.0, 0.0, 1.0);
			double high = clampf((d - ledge) / 22.0, 0.0, 1.0);
			shelves = reach;
			rim = lerpf(rim, slip * lower + (1.0 - slip) * high, reach);
			meadow = lerpf(meadow, smoothstep(0.75, 1.0, lower), reach);
		}
		double height = maxf(h, 5.0) * rim;
		if (rim < 1.0) {
			height += 1.5 * sin(height * 0.58 + x * 0.023 + z * 0.015) * sin((TAU * 0.5) * rim);
		}
		if (d < wall+72.0 && h > 45.0) {
			double weight = smoothstep(45.0,84.0,h)*(1.0-cleft)*smoothstep(15.0,50.0,channel);
			weight *= (1.0-shelves)*_bridge_clearance(x,z);
			auto face = cliff_profile(x,z,d,wall,h,fine);
			height = lerpf(height,face.x,weight);
			meadow = lerpf(meadow,face.y,weight);
		}
		return V2(height, meadow * 0.96);
	}

	double _fold(double x, double z, double h, double broad, double fold, double fine) const {
		double envelope = smoothstep(1400.0, 1900.0, z) * (1.0 - smoothstep(2620.0, 3030.0, z));
		double axis = 2460.0 + 66.0 * sin((z - 1990.0) * 0.007) + 35.0 * sin((z - 2410.0) * 0.014);
		double bank = absf(x - axis + 15.0 * fold);
		double slope = 1.0 - smoothstep(10.0, 340.0, bank);
		double floor_y = 46.0 + (2550.0 - z) * 0.019 + 5.0 * broad + 1.6 * fold + 0.42 * fine;
		double y = lerpf(h, floor_y, slope);
		y += 13.0 * smoothstep(34.0, 142.0, bank) * slope;
		// Tilted beds step down from the western ridge into the valley.
		double slip = absf(x - 1910.0 + (z - 2180.0) * 0.21 + 31.0 * fold + 22.0 * broad);
		double shoulder = 1.0 - smoothstep(0.0, 410.0, slip);
		y += shoulder * 86.0;
		y += 56.0 * (1.0 - smoothstep(131.0, 160.0, slip + fine * 5.3));
		y += 34.0 * (1.0 - smoothstep(227.0, 251.0, slip + fine * 6.3 - broad * 27.0));
		// Carry a shallow grass slope out to the south lip. Only the
		// eastern edge climbs above the turf line into broken stone.
		if (x > 1660.0 && x < 2050.0 && z > 2200.0 && z < 2620.0) {
			double reach = smoothstep(2200.0, 2270.0, z) * (1.0 - smoothstep(2530.0, 2620.0, z));
			reach *= smoothstep(1660.0, 1740.0, x) * (1.0 - smoothstep(1980.0, 2050.0, x));
			double u = x - 1830.0 - 0.18 * (z - 2360.0);
			double v = z - 2360.0;
			double grass = 201.0 - 0.058 * v + 2.8 * fold + 0.6 * fine;
			grass += 18.0 * smoothstep(5.0, 116.0, -u + 8.0 * fold);
			double seam = u + 0.49 * v + 6.0 * fold + 2.0 * fine;
			double bed = V2(seam - 107.0, (v + 27.0) * 0.51).length();
			double stone = 51.0 * (1.0 - smoothstep(7.0, 108.0, bed));
			stone += maxf(_fin(seam - 99.0, v + 30.0, 26.0, 59.0, 59.0), _fin(seam - 73.0, v - 18.0, 19.0, 37.0, 32.0));
			y = lerpf(y, grass + stone, reach);
		}
		// Low promontories turn the eye into the run. Leave the centre clear.
		double knoll = V2(x - 2120.0 + (z - 2690.0) * 0.26, (z - 2690.0) * 1.27).length() + 31.0 * fold;
		y += 51.0 * (1.0 - smoothstep(52.0, 320.0, knoll));
		y += 23.0 * (1.0 - smoothstep(156.0, 181.0, knoll + fine * 4.0));
		double spur = V2(x - 2290.0, (z - 2080.0) * 0.74).length();
		if (spur < 230.0) {
			y += 23.0 * (1.0 - smoothstep(30.0, 224.0, spur));
			// The talus is one ridge. The narrow exposed blades above it
			// rise in steps, with a saddle between them.
			double u = x - 2270.0 + (z - 2100.0) * 0.37 + fine * 2.0 + fold * 4.0;
			double v = z - 2100.0 + fine * 1.8;
			double bed = V2(u - 22.0, v * 0.39).length();
			y += 28.0 * (1.0 - smoothstep(7.0, 97.0, bed));
			double stone = _fin(u, v, 15.0, 23.0, 131.0);
			stone = maxf(stone, _fin(u + 11.0, v - 15.0, 14.0, 22.0, 79.0));
			stone = maxf(stone, _fin(u - 42.0, v + 56.0, 12.0, 20.0, 101.0));
			stone = maxf(stone, _fin(u - 9.0, v - 26.0, 13.0, 21.0, 50.0));
			// Broken wedges against the feet leave both silhouettes visible
			// on the approach and carry their bedding down to the scree.
			stone = maxf(stone, _fin(u + 16.0, v + 21.0, 12.0, 19.0, 54.0));
			stone = maxf(stone, _fin(u - 58.0, v + 37.0, 10.0, 17.0, 49.0));
			stone = maxf(stone, _fin(u - 24.0, v - 14.0, 11.0, 17.0, 39.0));
			y += stone;
		}
		// The southern rim breaks along several short steps, with grass
		// between the cliff bands.
		auto cap = V2(x - 2850.0 + 0.31 * (z - 2190.0), (z - 2190.0) * 0.63);
		double rim = 0.56 * cap.length() + 0.44 * maxf(absf(cap.x), absf(cap.y));
		double r = rim + fold * 15.0 + fine * 4.0 + broad * 24.0 + 0.11 * cap.y;
		double turf = 191.0;
		// Keep the bridge landing level. The meadow runs diagonally
		// past it, falling west into the trough beneath the stone ribs.
		if (r < 190.0) {
			double u = x - 2836.0 + 0.4 * (z - 2190.0);
			double v = z - 2190.0 - 0.3 * (x - 2836.0);
			double landing = V2(x - 2832.0, maxf(0.0, z - 2114.0)).length();
			double rise = 2.3 * fold + 0.65 * fine - 0.025 * v;
			rise -= 26.0 * smoothstep(10.0, 155.0, -u + 6.0 * fold);
			rise += 9.0 * (1.0 - smoothstep(12.0, 109.0, V2(u + 68.0, v - 91.0).length()));
			double ridge = u - 87.0 + 0.18 * v + 6.0 * fold + 1.5 * fine;
			double brow = V2(ridge, (v + 9.0) * 0.48).length();
			rise += 19.0 * (1.0 - smoothstep(6.0, 86.0, brow));
			double rock = _fin(ridge - 5.0, v + 27.0, 29.0, 64.0, 50.0);
			rise += maxf(rock, _fin(ridge + 13.0, v - 42.0, 23.0, 38.0, 27.0));
			double floor_d = V2(u + 5.0 + 0.14 * v + 3.0 * fold, (v - 72.0) * 0.55).length();
			rise -= 29.0 * (1.0 - smoothstep(18.0, 99.0, floor_d));
			double west = u + 87.0 + 0.08 * v + 6.0 * fold + 1.5 * fine;
			rise += 18.0 * (1.0 - smoothstep(8.0, 61.0, V2(west, (v - 26.0) * 0.48).length()));
			rise += maxf(_fin(west, v - 9.0, 23.0, 42.0, 32.0), _fin(west - 11.0, v - 62.0, 16.0, 29.0, 16.0));
			turf = 191.0 + rise * smoothstep(16.0, 63.0, landing);
		}
		y += 29.0 * (1.0 - smoothstep(175.0, 334.0, r));
		y += (28.0 + 14.0 * broad) * (1.0 - smoothstep(239.0, 262.0, r + fold * 16.0));
		y += 24.0 * (1.0 - smoothstep(198.0, 217.0, r + 7.2 * fine - 17.0 * broad));
		y = lerpf(y, turf, 1.0 - smoothstep(166.0, 190.0, r));
		return lerpf(h, y, envelope);
	}

	double _fin(double u, double v, double w, double l, double height) const {
		double d = maxf(absf(u) / w, absf(v + u * 0.41) / l);
		if (d >= 1.0) return 0.0;
		double face = 0.44 * (1.0 - d) + 0.56 * (1.0 - smoothstep(0.48, 1.0, d));
		return height * face * (1.0 + 0.29 * u / w + 0.15 * v / l);
	}

	V2 _outliers(double x, double z) const {
		if (x > 1600.0 && x < 3100.0 && z > 600.0 && z < 6550.0) return V2(-INF, 0);
		for (const auto &rock : skerries) {
			double dx = x - rock.x;
			double dz = z - rock.y;
			if (absf(dz) > rock.z + 38.0 || absf(dx) > rock.z * 1.5 + 38.0) continue;
			auto p = V2((dx + dz * 0.39) * 0.87, dz * 1.34);
			double facet = noise(x * 0.038, z * 0.042);
			if (rock.x > 3100.0 && rock.y < 900.0) {
				// A sheared pair of stacks and a low turf shelf across the gap.
				double u = dx + 0.52 * dz + facet * 3.0;
				double v = dz + facet * 2.0;
				double shelf = rock.z - V2(u, v * 1.52).length() + facet * 7.0;
				if (shelf < -26.0) continue;
				double cap = clampf(shelf / 16.0, 0.0, 1.0);
				double ridge = rock.w + 0.14 * u + facet * 3.0;
				if (rock.z > 60.0) {
					ridge += maxf(_fin(u - 29.0, v + 3.0, 17.0, 30.0, 74.0), _fin(u + 20.0, v - 9.0, 19.0, 30.0, 39.0));
					ridge += _fin(u + 1.0, v + 12.0, 19.0, 29.0, 28.0);
				}
				return V2(cap * ridge + minf(0.0, shelf) * 0.34, cap * 0.86);
			}
			double d = double(rock.z) - p.length() + facet * 9.0;
			if (d < -26.0) continue;
			double rim = clampf(d * 1.7 / rock.z, 0.0, 1.0);
			double top = rock.w * (1.0 + 0.27 * dx / rock.z) + facet * 2.3;
			return V2(rim * top + minf(0.0, d) * 0.34, rim * 0.67);
		}
		return V2(-INF, 0);
	}

	// low_tide.gd

	double bend(double t) const { return 130.0 * sin(t * TAU) - 17.0 * sin(t * TAU * 2.0); }

	V2 walk(double t) const { return HEAD + RUN * t + V2(RUN.y, -RUN.x).normalized() * bend(t); }

	V2 tide(double x, double z) const {
		auto p = V2(x, z);
		double broad = noise(x * 0.008, z * 0.007);
		double fold = noise(x * 0.027 + z * 0.013, z * 0.041);
		double fine = noise(x * 0.088, z * 0.105);
		auto q = p - CENTRE;
		double t = clampf(double((p.x - HEAD.x) * RUN.x + (p.y - HEAD.y) * RUN.y) / double(RUN.x * RUN.x + RUN.y * RUN.y), 0, 1);
		double across = (p - walk(t)).length();
		double width = 18.0 + 8.0 * sin(22 * t + 0.2) + 6.0 * cos(13 * t) + broad * 10.0;
		width += 9.0 * smoothstep(0.60, 0.77, t) * (1.0 - smoothstep(0.77, 0.91, t));
		width += 31.0 * (1.0 - smoothstep(0.07, 0.32, t));
		double sand = maxf(width, 10.8) - across + fold * 2.8 + fine * 0.87;
		// Shallow aprons at both ends. A darker channel loops between the
		// central spit and the broken sandbanks closer to the meadow.
		double shoal = V2((x - 2350) * 0.87, z - 6710).length();
		double deep = maxf(0.0, shoal - 340.0 + broad * 68.0);
		double shelf = broad * 3.9 + fold * 0.93 + 0.25 * fine;
		double bed = -11.5 + shelf - 0.086 * deep;
		// Tidal scour between the banks. Keep the blue channels deep
		// beyond the pale fans at the mouths of the tide pools.
		double channel = absf(x - 2450.0 - 79.0 * sin((z - 6340) * 0.016) + broad * 36.0);
		bed -= (11.0 + 4.0 * fold) * (1.0 - smoothstep(18.0, 151.0, channel));
		bed -= 7.0 * smoothstep(6740, 7080, z);
		double h = minf(1.55 + fold * 0.22 + fine * 0.08, 0.156 * sand);
		h = maxf(h, bed);
		// Keep the open pool beneath the meadow. Only the broken tip of
		// the sandbank clears the water, farther out towards the walk.
		auto back = V2(x - 2161.0 - 0.24 * (z - 6490), z - 6490);
		double bar = 25.0 - V2(back.x + 20.0 * sin(back.y * 0.028), back.y * 0.22).length() + broad * 15.0 + fold * 3.2;
		h = maxf(h, minf(1.17 + 0.32 * broad, bar * 0.088));
		double gut = absf(back.x - 74.0 - 29.0 * sin(back.y * 0.026));
		h -= 2.25 * (1.0 - smoothstep(0, 42, gut)) * (1.0 - smoothstep(97, 230, absf(back.y))) * smoothstep(25, 80, across);
		// Taper the shelf down to deep water before the edge of the stamp.
		double limit = minf(minf(x - 1800.0, 3110.0 - x), minf(z - 6070.0, 7310.0 - z));
		h -= 0.018 * pow(maxf(0.0, 134.0 - limit + 25.0 * broad), 2.0);
		double grass = 0.0;
		for (const auto &reef : reefs) {
			double dx = x - reef.x;
			double dz = z - reef.y;
			if (absf(dx) > reef.z * 1.7 + 24.0 || absf(dz) > reef.z + 16.0) continue;
			double edge = double(reef.z) - V2(dx * 0.76, (dz + 0.33 * dx) * 1.27).length() + fold * 3.3 + fine * 1.8;
			double crown = clampf(edge / (reef.z * 0.59), 0, 1);
			double rock = minf(edge * 0.50, 0) + reef.w * crown * (1.0 + 0.23 * broad + 0.09 * fine);
			if (rock > h) {
				h = rock;
				grass = smoothstep(0.78, 1.0, crown) * 0.76;
			}
		}
		if (absf(q.x) > 252 || absf(q.y) > 198) return V2(h, grass);
		// A steep seaward scarp, cut with rough ledges. A lower grass ramp
		// runs up the west side. Keep the high court level under all four walls.
		double r = V2(q.x, q.y * 1.25).length();
		double out = smoothstep(90, 134, r);
		double wind = smoothstep(-102.0, 30.0, q.x + 0.4 * q.y);
		double edge = 152.0 - V2(q.x + 0.18 * q.y, q.y * 1.27).length();
		edge += 16.0 * broad + 6.0 * fold + 3.2 * fine + 7.0 * sin(q.y * 0.091);
		double bench = 0.42 * smoothstep(-1, 17, edge) + 0.58 * smoothstep(26, 55, edge);
		double bank = lerpf(smoothstep(0, 58, edge), bench, wind);
		double height = 39.0 + out * (3.8 * broad + 1.3 * fold + 0.45 * fine);
		height = lerpf(39.0, height * bank + minf(edge * 0.45, 0), smoothstep(90, 116, r));
		double track_z = absf(q.y + 6.0 * sin((q.x + 90.0) * 0.066));
		double ramp = 1.0 - smoothstep(8.0, 57.0, track_z);
		if (q.x < -90.0) {
			double grade = 1.47 + 37.53 * smoothstep(-188.0, -90.0, q.x);
			height = lerpf(height, grade, ramp * smoothstep(-221, -172, q.x));
		}
		if (height > h) {
			h = height;
			grass = smoothstep(3.4, 7.0, h) * (1.0 - 0.42 * out * (1.0 - bank));
		}
		return V2(h, grass);
	}

	// high_falls.gd
	static double falls_axis(double x) {
		return 2391.0 + 46.0 * sin((x - 3400.0) * 0.0106) + 28.0 * smoothstep(3690.0, 3900.0, x) - 50.0 * smoothstep(3940.0, 4180.0, x);
	}

	static double falls_width(double t) {
		return (15.0 + 13.0 * smoothstep(8.0, 47.0, -t)) * smoothstep(-92.0, -62.0, t);
	}
	static V2 falls_channel(double x, double z) {
		double u = x - 3930.0, v = z - 2320.0;
		double t = (2.0 * v - u) / sqrt(5.0);
		return V2((2.0 * u + v) / sqrt(5.0), t <= 0.0 ? falls_width(t) : 0.0);
	}

	V2 high_falls(V2 land, double x, double z) const {
		double broad = wind(x * 0.005, z * 0.005);
		double fold = wind(x * 0.018, z * 0.018);
		double fine = wind(x * 0.079, z * 0.079);
		double u = x - 3930.0;
		double v = z - 2320.0;
		double side = z - falls_axis(x);
		double edge = 1.0 - pow((u + 40.0) / 490.0, 2.0) - pow((v - 8.0) / 283.0, 2.0);
		double shore = 188.0 * edge + 31.0 * broad + 13.0 * fold + 4.0 * fine;
		if (shore <= -48.0) return land;
		double noise = 7.0 * broad + 3.7 * fold + 0.65 * fine;
		double q = absf(side) + noise;
		double downhill = 1.0 - smoothstep(3460.0, 3860.0, x);
		double h = 6.0 + 23.0 * downhill + 0.52 * noise + smoothstep(12.0, 85.0, q) * 12.0;
		// Lower ledges and rock outcrops enclose the grass without shading it all.
		double k = side + noise + 8.0 * sin(u * 0.031);
		double shelf = smoothstep(44.0, 126.0, q);
		h += shelf * (28.0 + 18.0 * sin(0.024 * u + 0.012 * v) + noise);
		double fin = _fin(k + 97.0, u + 309.0, 58.0, 111.0, 90.0);
		fin = maxf(fin, _fin(k - 96.0, u + 224.0, 55.0, 86.0, 63.0));
		fin = maxf(fin, _fin(k - 117.0, u - 74.0, 72.0, 102.0, 86.0));
		fin = maxf(fin, _fin(k + 126.0, u - 235.0, 59.0, 99.0, 89.0));
		h += fin;
		// A sea - level plunge pool tapering to a narrow, open sound.
		double pool = sqrt(pow(u + 19.0, 2.0) + pow((v - 44.0) * 1.24, 2.0)) - 91.0;
		double sound = maxf(-u, absf(side) - 24.0 - 0.12 * maxf(0.0, u - 225.0));
		double bank = minf(pool, sound) + noise * 0.67;
		h = lerpf(-13.0, h, smoothstep(-22.0, 18.0, bank));
		// Local axes across and out from the southwest - facing cliff. A low
		// saddle in the crest feeds the fall between two tilted buttresses.
		double s = (2.0 * u + v) / sqrt(5.0);
		double t = (2.0 * v - u) / sqrt(5.0);
		double outside = smoothstep(17.0, 66.0, absf(s));
		double face = t + outside * (0.64 * maxf(0.0, s - 20.0) + noise * 1.7 + 9.0 * sin(s * 0.053));
		double cap = 156.0 + outside * (12.0 + noise * 2.0 + 14.0 * cos(0.042 * s));
		cap += _fin(s + 62.0 + fold * 7.0, t + 53.0, 43.0, 86.0, 55.0);
		cap += _fin(s - 91.0 + fold * 7.0, t + 94.0, 61.0, 87.0, 83.0);
		cap += _fin(s + 133.0, t + 103.0, 35.0, 67.0, 35.0);
		double width = falls_width(t);
		double rim = absf(s) - width;
		double bed = 156.0 - 2.5 * smoothstep(0.0, 4.0, -rim) + 3.7 * smoothstep(0.0, 9.0, rim);
		cap = lerpf(bed, cap, smoothstep(0.0, 16.0, rim));
		double crest = 1.0 - smoothstep(0.0, 6.0 + outside * 43.0, face);
		crest *= (1.0 - smoothstep(104.0, 225.0, absf(s) + noise)) * smoothstep(-228.0, -95.0, t + noise);
		h = lerpf(h, cap, crest);
		h = lerpf(-28.0, h, smoothstep(-14.0, 45.0, shore));
		double grass = (1.0 - smoothstep(3.0, 25.0, fin)) * (1.0 - 0.82 * crest);
		grass *= 1.0 - crest * (1.0 - smoothstep(0.0, 4.0, rim));
		if (h <= land.x) return land;
		return V2(h, grass);
	}

	// hidden_valley.gd. The brook feeds a hanging lip on the east coast.
	static constexpr double LIP = 3940.0, SOURCE = 3150.0, DROP = 42.0;
	static double axis(double x) {
		return 3506.0 + 0.104 * (x - 3440.0) + 34.0 * sin((x - 2970.0) * TAU / 590.0);
	}
	static zsland::V3 brook(double x) {
		double reach = 1.0 - smoothstep(3860.0, LIP, x);
		double bend = 12.0 * sin((x - 3180.0) * 0.029) + 4.0 * sin((x - 3310.0) * 0.057);
		double centre = lerpf(axis(LIP), axis(x) + bend, reach);
		double width = 6.4 + reach * (1.65 * sin(x * 0.038) + 0.62 * sin(x * 0.108) + 4.5 * exp(-pow((x - 3460.0) / 46.0, 2.0)));
		double level = DROP + 0.022 * (LIP - x) + 4.0 * (1.0 - smoothstep(3260.0, 3380.0, x));
		return zsland::V3(centre, width * smoothstep(SOURCE, SOURCE + 20.0, x), level);
	}

	V2 hidden_valley(V2 land, double x, double z) const {
		double side = z - axis(x);
		double q = absf(side);
		if (q >= 184.0) return land;
		double mix_in = smoothstep(2960.0, 3060.0, x) * (1.0 - smoothstep(3970.0, 4050.0, x));
		mix_in *= 1.0 - smoothstep(98.0, 184.0, q);
		if (mix_in <= 0.0) return land;
		double broad = wind(x * 0.005, z * 0.005);
		double fold = wind(x * 0.018, z * 0.018);
		double fine = wind(x * 0.079, z * 0.079);
		auto channel = brook(x);
		double bank = absf(z - channel.x) - channel.y;
		double apron = smoothstep(0.0, 26.0, bank);
		double terrain = channel.z + (1.12 + 0.45 * fold + 0.18 * fine) * smoothstep(0.0, 6.0, bank);
		terrain += apron * (2.7 + 2.8 * broad + 1.25 * fold + 0.28 * fine + 0.041 * q);
		terrain -= 1.38 * smoothstep(0.0, 4.8, -bank);
		terrain += 12.0 * (1.0 - smoothstep(3060.0, 3160.0, x));
		double face = q + 10.0 * broad + 5.0 * fold + 1.9 * fine + 11.0 * sin(x * 0.023 + side * 0.014);
		double wall = smoothstep(38.0, 108.0, face);
		double peak = 0.5 + 0.5 * sin(x * 0.017 + side * 0.019);
		double height = 20.0 + 18.0 * peak + 9.0 * broad;
		if (side < 0.0) height += 27.0;
		double ribs = 0.0;
		if (q > 24.0) {
			double t = x + side * 0.34 + 6.0 * fold + 2.0 * fine;
			if (side < 0.0) {
				ribs = maxf(_fin(side + 88.0, t - 3175.0, 35.0, 81.0, 54.0), _fin(side + 108.0, t - 3400.0, 39.0, 96.0, 87.0));
				ribs = maxf(ribs, _fin(side + 71.0, t - 3500.0, 24.0, 49.0, 44.0));
				ribs = maxf(ribs, _fin(side + 85.0, t - 3745.0, 32.0, 92.0, 82.0));
			} else {
				ribs = maxf(_fin(side - 91.0, t - 3330.0, 35.0, 72.0, 57.0), _fin(side - 77.0, t - 3680.0, 24.0, 53.0, 37.0));
				ribs = maxf(ribs, _fin(side - 95.0, t - 3920.0, 35.0, 73.0, 59.0));
			}
		}
		double ledge = smoothstep(69.0, 83.0, face + 7.0 * fold) * (6.0 + 14.0 * peak);
		double notch = 1.0;
		if (side > 0.0) {
			double gap = minf(absf(x - 3150.0), absf(x - 3520.0));
			notch = 0.13 + 0.87 * smoothstep(35.0, 172.0, gap);
		}
		terrain += (height * wall + ledge + ribs) * notch * smoothstep(14.0, 34.0, bank);
		double edge = x - LIP - smoothstep(8.0, 59.0, q) * (19.0 + 15.0 * broad + 5.0 * fold);
		terrain = lerpf(terrain, -10.0 - 0.29 * maxf(edge, 0.0), smoothstep(0.0, 6.0 + 0.16 * q, edge));
		double grass = smoothstep(0.2, 2.7, bank) * (1.0 - smoothstep(0.0, 24.0, ribs));
		return land.lerp(V2(terrain, grass), mix_in);
	}

	// strand.gd

	V2 strand(double x, double z) const {
		if (x < 2940.0 || z < 3120.0 || z > 5390.0) return V2(-INF, 0);
		double broad = wind(x * 0.005, z * 0.005);
		double fold = wind(x * 0.018, z * 0.018);
		double rough = wind(x * 0.079, z * 0.079);
		auto strand = _coast(x, z, broad, fold, rough);
		return headland(strand, x, z, broad, fold, rough);
	}

	V2 _coast(double x, double z, double broad, double fold, double rough) const {
		double s = z - 4230.0;
		// Cut a bay through the flank. Two unequal scoops leave a little
		// tongue of pale sand near the middle of the landing run.
		double bay = V2(x - 4420.0, s * 1.08).length() - 821.0;
		bay += 41.0 * exp(-s * s / 5400.0) + broad * 24.0 + fold * 7.0 + rough * 1.5;
		double edge = 918.0 - V2(x - 3270.0, s * 0.97).length();
		edge += broad * 85.0 + fold * 18.0 + rough * 5.0;
		double west = (x - 2990.0) * 1.8 + broad * 52.0 + fold * 18.0;
		// Leave the sand strip and crofts together, with detached headlands
		// beyond both ends of the beach.
		double bend = clampf((3500.0 - x) / 500.0, 0.0, 1.0);
		double channel = absf(absf(s + 82.0 * bend) - 481.0 + 167.0 * bend * bend + 53.0 * broad + 15.0 * fold) - 77.0;
		double d = minf(channel, minf(bay, minf(edge, west)));
		// Low machair on the sheltered side, rising to broken bluffs on the
		// exposed coast. The west shoulder overlaps the neighbouring ridge.
		double bluff = smoothstep(382.0, 612.0, absf(s) + broad * 36.0);
		bluff *= 1.0 - smoothstep(-10.0, 109.0, edge - bay);
		if (d <= 0.0) {
			return _shallows(x, z, d, bluff, broad, fold, rough);
		}
		double north = 1.0 - smoothstep(44.0, 416.0, V2(x - 3630.0, (z - 3525.0) * 1.37).length() + fold * 19.0);
		double south = 1.0 - smoothstep(34.0, 340.0, V2(x - 3420.0, (z - 4950.0) * 1.32).length() + fold * 26.0);
		double rise = smoothstep(0.0, 396.0, 3540.0 - x);
		double turf = 10.0 + rise * 35.0 + maxf(north * 82.0, south * 44.0);
		turf += (broad * 12.0 + fold * 3.1 + rough * 0.52) * (0.44 + rise + bluff * 0.42);
		double cliff = smoothstep(0.0, 29.0 + fold * 11.0, d);
		double lip = turf * cliff;
		lip += 1.4 * sin(lip * 0.57 + broad * 4.0) * (1.0 - cliff);
		// Oblique swales interrupt the dune crest and open small sandy paths.
		double wave = sin(d * 0.15 + s * 0.036 + broad * 3.0);
		double dune = d + fold * 13.0 + broad * 17.0 + wave * 4.5;
		double lawn = smoothstep(94.0, 164.0, dune);
		double sand = minf(3.1, d * (0.024 + fold * 0.003));
		double crest = (1.0 - smoothstep(0.0, 43.0, absf(dune - 126.0)));
		double y = lerpf(sand, turf, lawn) + crest * (1.7 + wave * 1.2 + fold);
		y = lerpf(y, lip, bluff);
		double grass = lerpf(lawn, cliff, bluff);
		// The hard sand has a shallow fall towards the water. Ease into the
		// adjoining dune rather than cutting a straight edge along the beach.
		double strip = maxf(absf(x - 3550.0) - 24.0, absf(s) - 262.0);
		double free = smoothstep(0.0, 34.0, strip);
		y = lerpf(2.12 - 0.009 * (x - 3550.0), y, free);
		// Round the foreshore into one continuous slope.
		if (x > 3574.0 && absf(s) < 440.0) {
			double beach = smoothstep(3574.0, 3596.0, x) * (1.0 - smoothstep(300.0, 440.0, absf(s)));
			y += beach * 0.74 * smoothstep(0.0, 24.0, d) * (1.0 - smoothstep(25.0, 92.0, d));
		}
		grass *= free;
		// Ease the entire hillside down to a single pasture. Individual
		// foundations follow the grade instead of cutting holes in the dune.
		auto home = V2(x - 3420.0, (z - 4192.0) * 0.64);
		double pasture = 1.0 - smoothstep(47.0, 100.0, home.length());
		if (pasture > 0.0) {
			double grade = 12.1 - 0.093 * home.x + 0.37 * fold + 0.11 * rough;
			y = lerpf(y, grade, pasture);
			grass = lerpf(grass, 1.0, pasture);
			for (const auto &c : crofts) {
				double pad = 1.0 - smoothstep(9.0, 24.0, V2(x - c.x, z - c.z).length());
				y = lerpf(y, c.y, pad);
				grass = maxf(grass, pad);
			}
		}
		return V2(y, grass);
	}

	V2 _shallows(double x, double z, double d, double bluff, double broad, double fold, double rough) const {
		double deep = -d;
		double y = -deep * (0.020 + bluff * 0.46);
		double grass = 0.0;
		if (x > 3510.0 && z > 3640.0 && z < 4900.0) {
			// Work in metres along the bay. Distance to the nearest shore
			// folds over in the middle of the sound and would fork the bars.
			double s = z - 4280.0;
			double runnel = absf(deep - 87.0 - fold * 10.0 - broad * 19.0);
			y -= 0.94 * smoothstep(0.0, 25.0, deep) * (1.0 - smoothstep(45.0, 105.0, deep));
			y -= (2.8 + 1.9 * broad) * (1.0 - smoothstep(0.0, 65.0, runnel)) * smoothstep(0.0, 35.0, deep);
			double u = x - 3770.0 - 57.0 * sin((s + 105.0) * 0.012) - 0.18 * s;
			double v = x - 4050.0 + 66.0 * sin((s - 64.0) * 0.009) + 0.14 * s;
			double inner = V2(u + broad * 17.0 + fold * 5.0, s * 0.16).length();
			double outer = V2(v + broad * 24.0 + fold * 8.0, (s - 30.0) * 0.21).length();
			double bar = minf(inner, outer + 9.0);
			if (bar < 102.0) {
				double top = 0.96 + fold * 0.15 - 7.6 * smoothstep(10.0, 102.0, bar);
				double taper = smoothstep(0.0, 39.0, deep) * (1.0 - smoothstep(74.0, 102.0, bar));
				y = lerpf(y, maxf(y, top), taper);
			}
			// Long axes all follow the bedding of each rib. The shallower,
			// sloping ends of the rocks turn into separate topographic reefs.
			const auto &rocks = z < 4300.0 ? north_rocks : south_rocks;
			double rake = z < 4300.0 ? -0.45 : 0.35;
			for (const auto &p : rocks) {
				double dx = x - p.x;
				if (absf(dx) > p.z * 1.5 + 75.0) continue;
				double ledge = double(p.z) - V2(dx * 0.86, (z - p.y - dx * rake) * 1.18).length();
				ledge += broad * 7.0 + fold * 6.4 + rough * 2.7;
				if (ledge <= 0.0) {
					y = maxf(y, ledge * 0.23);
					continue;
				}
				double cap = smoothstep(0.0, p.z * 0.58, ledge);
				double h = p.w * (0.86 + 0.14 * broad + 0.09 * fold - 0.15 * dx / p.z);
				if (h * cap > y) {
					y = h * cap;
					grass = smoothstep(0.52, 1.0, cap);
				}
			}
		}
		// Deepen beyond the skerries along the scalloped shelf break.
		double drop = minf(minf(x - 2940.0, 4530.0 - x), minf(z - 3120.0, 5390.0 - z));
		double reach = broad * 105.0 + fold * 28.0 - 0.00026 * (z - 4230.0) * (z - 4230.0);
		drop += reach * smoothstep(4130.0, 4480.0, x);
		y -= 115.0 * (1.0 - smoothstep(0.0, 150.0, drop));
		return V2(y, grass);
	}

	// flight_headland.gd

	V2 headland(V2 bay, double x, double z, double broad, double fold, double rough) const {
		double v = x - CREST.x;
		double u = z - CREST.y;
		if (v < -370 || v > 755 || u < -220 || u > 380) return bay;
		// The outer cliff hugs the crest. The inner hillside opens out into
		// low dunes past the last pair of piers.
		double inland = smoothstep(-25.0, 70.0, u);
		double coast = 73.0 + 17.0 * sin(v * 0.031) + 13.0 * broad + 7.0 * fold;
		double wide = smoothstep(85.0, 245.0, v) * (1.0 - smoothstep(330.0, 475.0, v));
		double width = coast + 37.0 * wide + inland * 92.0;
		double edge = absf(u) - width + 1.6 * rough;
		double toe = v - 646.0 + 0.006 * u * u + 22.0 * broad + 10.0 * fold;
		double back = -v - 216.0 + 0.002 * u * u;
		double blend = smoothstep(-6.0, 53.0 + inland * 46.0, edge);
		blend = maxf(blend, smoothstep(-8.0, 71.0, toe));
		blend = maxf(blend, smoothstep(0.0, 128.0, back));
		if (blend >= 1.0) return bay;
		// A rounded brow leads into a steady descent, easing to a flat
		// landing meadow for the last 150 metres.
		double grade = 72.0 - 0.12 * maxf(v, 0.0);
		grade -= 0.00021 * pow(minf(v, 0.0), 2.0);
		double side = smoothstep(22.0, 95.0, absf(u));
		double rolls = 4.2 * broad + 2.0 * fold + 0.31 * rough;
		grade += rolls * (0.23 + side) + side * (inland * 18.0 - 3.5);
		double strip = maxf(absf(v - 519.0) - 74.0, absf(u) - 19.0);
		double flat = 1.0 - smoothstep(0.0, 49.0, strip);
		double y = lerpf(maxf(grade, LANDING + rolls - 0.035 * maxf(0.0, v - 480)), LANDING, flat);
		// Pale sand wraps the end of the spit.
		double beach = smoothstep(-25.0, 7.0, toe + fold * 6.0);
		y = lerpf(y, 1.75 + 0.28 * fold, beach);
		return V2(y, 1.0 - beach).lerp(bay, blend);
	}

	// coast_isles.gd

	double _shelf(double d) const { return d > -30.0 ? d * 0.2 : -6.0 + (d + 30.0) * 0.65; }

	double _strata(double y, double bed, double k, double x, double z) const {
		double t = y + (x * 0.018 + z * 0.011) + (_n(x * 0.008, z * 0.008) - 0.5) * 5.0;
		double f = t / bed;
		double flat = (std::floor(f) + smoothstep(0.65, 1.0, f - std::floor(f))) * bed;
		return lerpf(y, flat - (t - y), k);
	}

	V2 _last_meadow(double u, double s, double x, double z) const {
		double base = 1.0 - V2((u - 8.0) / 240.0, (s + 76.0) / 164.0).length();
		double beach = V2(u + 107.0, (s - 285.0) * 0.88).length() - 230.0;
		double roll = _n(x * 0.013, z * 0.013) - 0.5;
		double grit = _n(x * 0.052, z * 0.052) - 0.5;
		double inside = beach + roll * 5.0 + grit * 1.4;
		// Broaden the seaward side of the bend, then rejoin the waterfall headland.
		double ridge_width = smoothstep(34.0, 154.0, s) * (1.0 - smoothstep(375.0, 473.0, s));
		double bend = sin((s - 154.0) * 0.026);
		double axis = 226.0 + 38.0 * bend + ridge_width * (16.0 - 13.0 * bend);
		double offset = absf(u - axis);
		double outer = lerpf(296.0 + 17.0 * sin(s * 0.035), axis + 58.0, smoothstep(86.0, 201.0, s)) - u + 44.0 * ridge_width;
		double point = (1.0 - V2((u - 229.0) / 82.0, (s - 505.0) / 108.0).length()) * 82.0;
		double end = 464.0 - s + 0.31 * (u - 98.0) + 17.0 * sin(u * 0.057);
		// Clip the far side of the beach ellipse so it opens out to sea.
		double hook = minf(minf(inside, outer), minf(minf(end, s + 12.0), u - 21.0));
		double weather = (roll * 32.0 + grit * 12.0) * smoothstep(8.0, 58.0, inside);
		double d = maxf(maxf(base * 164.0, hook), point) + weather;
		double cut = absf(s - FALL_S) - 17.0 - maxf(0.0, FALL_U - u) * 0.19;
		double alcove = maxf(u - FALL_U + 5.0, cut + grit * 4.0);
		d = minf(d, alcove);
		double sheltered = (1.0 - smoothstep(95.0, 186.0, u)) * smoothstep(78.0, 164.0, s) * (1.0 - smoothstep(422.0, 519.0, s));
		// Low detached skerries around the outer lip of the cove.
		// Include the outlying pair south of the cape and the 130 m
		// falloff of the surrounding shelf.
		if (u < 200.0 && s > 90.0 && s < 800.0 && u > -315.0) {
			for (const auto &r : meadow_reefs) {
				double rock_edge = double(r.z) - V2(u - r.x, (s - r.y) * 1.34).length() + roll * 8.0 + grit * 3.0;
				if (rock_edge > 0.0 && d <= 0.0) {
					return V2(r.w * smoothstep(0.0, r.z * 0.84, rock_edge), 0.6 * smoothstep(6.0, r.z, rock_edge));
				}
				d = lerpf(d, maxf(d, rock_edge), smoothstep(-130.0, -68.0, rock_edge));
			}
		}
		if (d <= 0.0) {
			double lagoon = smoothstep(-195.0, -90.0, d) * sheltered;
			// Sweep a deeper tongue into the sandy shelf, keeping the
			// shoreline at zero depth around every reef.
			double channel = smoothstep(0.0, 70.0, -d) * (1.0 - smoothstep(22.0, 94.0, absf(s - 268.0 - 0.4 * u + roll * 34.0)));
			return V2(_shelf(d * lerpf(1.65, 0.34 + roll * 0.16 + grit * 0.07, lagoon)) - channel * 3.4, 0);
		}
		double crown = 59.0 - 0.09 * u + roll * 14.0 + grit * 2.0;
		double lip = smoothstep(-7.0, 59.0, s);
		double slope = 10.0 + 0.036 * s + roll * 5.0 + grit * 0.85;
		double climb = smoothstep(143.0, 512.0, s);
		slope += 49.0 * climb * smoothstep(95.0, 210.0, u);
		double crest = 1.0 - smoothstep(12.0 + 22.0 * ridge_width, 65.0 + 36.0 * ridge_width, offset);
		slope += crest * (19.0 + 13.0 * climb) * smoothstep(74.0, 172.0, s);
		double top = lerpf(crown, slope, lip);
		// Two descending benches face the abbey across the tidal flats.
		// A gully between them opens towards the sand.
		if (u < -54.0 && s > -125.0) {
			double reach = smoothstep(54.0, 128.0, -u) * smoothstep(-125.0, -46.0, s);
			double gully = absf(u + 143.0 - 0.51 * s + roll * 31.0 + grit * 7.0);
			double bed = d + roll * 29.0 + grit * 14.0 + 16.0 * sin(u * 0.082 + s * 0.02) - 66.0 * (1.0 - smoothstep(5.0, 65.0, gully));
			double ledge = 14.0 + 0.09 * d + roll * 9.0 + grit * 2.0;
			ledge += 24.0 * smoothstep(3.0, 39.0, bed + 14.0 * sin(s * 0.087));
			top = lerpf(top, minf(top, ledge), reach * (1.0 - smoothstep(44.0, 63.0, bed)));
		}
		double pad = 1.0 - smoothstep(23.0, 104.0, V2(u - 229.0, s - 505.0).length());
		top = lerpf(top, 111.0, pad);
		// A tilted lawn falling away after the takeoff run.
		double strip = 1.0 - smoothstep(0.0, 15.0, maxf(absf(s - u * 0.27) - 4.5, absf(u) - 37.0));
		top = lerpf(top, 60.0 - 0.008 * u - 0.115 * s, strip);
		double wall = 17.0 + 9.0 * roll + 8.0 * grit;
		double throat = (1.0 - smoothstep(7.0, 26.0, absf(s - FALL_S))) * (1.0 - smoothstep(5.0, 30.0, absf(u - FALL_U)));
		top = lerpf(top, FALL_HEIGHT - 0.6 + 0.11 * (u - FALL_U), throat);
		wall = lerpf(wall, 5.0, throat);
		double cap = smoothstep(wall * 0.61, wall, d);
		double rock = lerpf(_strata(top * clampf(d / wall, 0.0, 1.0), 9.0, 0.58, x, z), top, cap);
		double sand = minf(d * 0.061, 3.2);
		double dunes = smoothstep(28.0 - 9.0 * ridge_width, 128.0 - 36.0 * ridge_width, d);
		double bay = smoothstep(39.0, 125.0, s) * (1.0 - smoothstep(385.0, 485.0, s)) * (1.0 - smoothstep(182.0, 259.0, u));
		bay *= smoothstep(0.0, 22.0, cut);
		// Lower the inside shoulder towards the beach on the near bend.
		double fold = 1.0 - smoothstep(0.0, 57.0, absf(s - 308.0 + grit * 24.0));
		bay *= smoothstep(11.0 + 17.0 * ridge_width, 49.0 + 18.0 * ridge_width, offset + roll * 18.0 + fold * 11.0);
		return V2(lerpf(rock, lerpf(sand, top, dunes), bay), lerpf(cap, smoothstep(20.0 - 6.0 * ridge_width, 55.0 - 14.0 * ridge_width, d), bay));
	}

	V2 _sound(double u, double s, double x, double z) const {
		double d;
		double top;
		double wall;
		if (u < 5.0) {
			double cape = 1.0 - V2((u + 168.0) / 215.0, (s - 105.0) / 317.0).length();
			double recess = 13.0 * smoothstep(16.0, 97.0, s) + 10.0 * smoothstep(97.0, 134.0, s);
			recess *= 1.0 - smoothstep(155.0, 316.0, s);
			d = minf(cape * 215.0, -u - 6.0 - 3.2 * sin(s * 0.038) - recess);
			top = 81.0 + 0.046 * s - 0.054 * u + 9.0 * smoothstep(216.0, 353.0, s);
			top += 23.0 * smoothstep(49.0, 154.0, -u) * (1.0 - smoothstep(119.0, 249.0, s));
			wall = 12.0;
			{
				// The outer face runs along the fault, breaking west in a
				// pair of stepped points. Retain the arch and slit to the east.
				double seaward = smoothstep(140.0, 284.0, -u);
				double rake = s - 0.47 * u;
				double joint = sin(rake * 0.033) + 0.43 * sin(rake * 0.068 + 1.3);
				d += seaward * (joint * 29.0 + (_n(x * 0.021, z * 0.021) - 0.5) * 29.0);
				top += seaward * (9.0 * joint + 15.0 * sin(rake * 0.014));
				wall += seaward * (14.0 + 8.0 * joint);
			}
		} else {
			double outer = 129.0 - 0.12 * (s - 224.0) - 0.0017 * (s - 275.0) * (s - 275.0);
			double fault = 14.0 + 2.0 * sin(s * 0.072) + 14.0 * (1.0 - smoothstep(217.0, 312.0, s));
			double point = 212.0 - 0.47 * (u - 60.0) + 0.18 * absf(u - 68.0);
			d = minf(minf(u - fault, outer - u), minf(s - point, 398.0 - s));
			top = 84.0 + 0.18 * (s - 220.0) - 0.21 * (u - 24.0);
			wall = 14.0 + 17.0 * smoothstep(34.0, 88.0, u) + 34.0 * (1.0 - smoothstep(200.0, 279.0, s));
			if (u > 100.0) {
				for (const auto &rock : coast_rocks) {
					if (absf(u - rock.x) > rock.z + 42.0 || absf(s - rock.y) > rock.z + 42.0) continue;
					double r = double(rock.z) - V2(u - rock.x, (s - rock.y) * 0.80).length();
					if (r <= d) continue;
					d = r;
					top = rock.w;
					wall = rock.z * 0.94;
				}
			}
		}
		if (d < -62.0) return V2(-INF, 0);
		double warp = (_n(x * 0.049, z * 0.049) - 0.5) * 9.0 + (_n(x * 0.14, z * 0.14) - 0.5) * 4.0;
		d += warp + (_n(x * 0.014, z * 0.014) - 0.5) * minf(23.0, absf(u) * 0.24);
		if (d <= 0.0) return V2(_shelf(d * 3.6), 0);
		top += (_n(x * 0.013, z * 0.013) - 0.5) * 9.0 + (_n(x * 0.036, z * 0.036) - 0.5) * 2.3;
		if (u > 5.0 && u < 117.0 && s < 325.0) {
			double ridge = 1.0 - absf(2.0 * _n(x * 0.052, z * 0.028) - 1.0);
			d += (ridge - 0.5) * minf(d * 0.85, 13.0) * (1.0 - smoothstep(90.0, 117.0, u)) * (1.0 - smoothstep(290.0, 325.0, s));
		}
		double lip = smoothstep(wall * 0.78, wall + 3.0, d);
		double y = _strata(top * pow(clampf(d / wall, 0.0, 1.0), 1.18), 10.0, 0.64, x, z);
		if (u > 5.0 && u < 116.0 && s < 285.0) {
			double apron = (1.0 - smoothstep(203.0, 285.0, s)) * smoothstep(5.0, 28.0, u) * (1.0 - smoothstep(90.0, 116.0, u));
			y = lerpf(y, _strata(y, 22.0, 0.78, x, z), apron);
		}
		auto result = V2(lerpf(y, top, lip), lip * 0.97);
		if (d < wall+72.0 && top > 45.0) {
			double weight = smoothstep(45.0,74.0,top);
			auto face = cliff_profile(x,z,d,wall,top,warp*0.14);
			result = result.lerp(V2(face.x,face.y*0.97),weight);
		}
		if (u < -185.0) {
			double shelf = smoothstep(185.0, 294.0, -u) * (0.5 + 0.5 * sin(s * 0.037 + u * 0.014));
			double shoulder = 0.47 * clampf(d / 17.0, 0.0, 1.0) + 0.53 * smoothstep(43.0, 68.0, d);
			double cut = _strata(top * shoulder, 8.0, 0.62, x, z);
			double flat = smoothstep(15.0, 21.0, d) * (1.0 - smoothstep(39.0, 47.0, d));
			result = result.lerp(V2(cut, maxf(flat, smoothstep(60.0, 72.0, d)) * 0.97), shelf);
		}
		return result;
	}

	V2 _bench(V2 land, double depth, double cap, double wall, double x, double z) const {
		if (depth <= -12.0) return land;
		if (depth <= 0.0) {
			double bed = _shelf(depth * 3.6);
			if (bed <= land.x) return land;
			return V2(lerpf(maxf(land.x, -100.0), bed, smoothstep(-12.0, -7.0, depth)), 0.0);
		}
		if (land.x >= cap) return land;
		double rise = cap * clampf(depth / wall, 0.0, 1.0);
		// Roll the lip over several terrain samples so individual triangles
		// do not carry points of grass down an otherwise sheer wall.
		double turf = smoothstep(wall - 7.0, wall, depth);
		double h = lerpf(_strata(rise, 8.0, 0.50, x, z), cap, turf);
		return h > land.x ? V2(h, turf) : land;
	}

	V2 _benches(V2 land, double u, double s, double x, double z) const {
		double fold = _n(x * 0.024, z * 0.034) - 0.5;
		double edge = 9.0 * fold + 2.3 * (_n(x * 0.098, z * 0.098) - 0.5);
		// The low spur falls away to the skerries. Cut two bays out of its toe.
		auto toe = V2(u - clampf(u, 79.0, 111.0), s - 196.0 + 0.44 * (u - 90.0));
		double low = 25.0 - toe.length() + edge;
		low -= 9.0 * (1.0 - smoothstep(0.0, 14.0, absf(u - 97.0)));
		low -= 13.0 * smoothstep(110.0, 134.0, u);
		land = _bench(land, low, 23.0 - 0.32 * (u - 90.0) + 0.20 * (s - 177.0) + 5.0 * fold, 10.0, x, z);
		// The middle bed has a shallow crossfall. Steepen its two shoulders
		// outside the wheel track and taper the west tip back into the fault.
		double front = 174.0 + 0.39 * maxf(65.0 - u, 0.0) + 0.36 * maxf(u - 102.0, 0.0);
		front += 8.0 * (1.0 - smoothstep(0.0, 17.0, absf(u - 80.0)));
		double west = 29.0 + 0.74 * maxf(211.0 - s, 0.0);
		double east = 131.0 - 0.39 * absf(215.0 - s);
		double mid = minf(minf(u - west, east - u), minf(s - front, 249.0 - s)) + edge;
		double shoulder = smoothstep(4.0, 18.0, absf(s - 201.0));
		double crown = 48.0 - 0.036 * (u - 76.0) + 0.025 * (s - 201.0);
		crown += shoulder * (4.0 * fold + 0.19 * (s - 201.0) - 0.13 * (u - 75.0));
		land = _bench(land, mid, crown, 11.0, x, z);
		// High tongue tapers toward the channel and exposes the eastern wall.
		auto tongue = V2(u - clampf(u, 49.0, 73.0), s - 237.0 + 0.24 * (u - 62.0));
		double high = 23.0 - tongue.length() + edge - 0.30 * maxf(60.0 - u, 0.0);
		return _bench(land, high, 66.0 - 0.23 * (u - 47.0) + 0.10 * (s - 222.0) + 3.7 * fold, 10.0, x, z);
	}

	// The open-sea base is raised by the ridge, the Strand, then the local
	// islands in layout order. Round each winning height through Vector2.
	V2 apply(V2 base, double x, double z, double &lift) const {
		lift = 0;
		if (box.has_point(godot::Vector2(x, z))) {
			V2 h = ridge(x, z);
			if (x >= 3330.0 && x < 4450.0 && z >= 1980.0 && z < 2680.0) h = high_falls(h, x, z);
			if (x > 2890.0 && z > 3000.0 && z < 5600.0) {
				V2 beach = strand(x, z);
				if (beach.x > h.x) h = beach;
				if (x >= 2960.0 && x < 4050.0 && z >= 3230.0 && z < 3765.0) h = hidden_valley(h, x, z);
			}
			if (h.x + sea_y > base.x) {
				lift = h.x + sea_y - base.x;
				base = V2(h.x + sea_y, h.y);
			}
		}
		for (const Site &site : sites) {
			const double dx = x - site.x, dz = z - site.z;
			if (dx * dx + dz * dz >= site.radius * site.radius) continue;
			const double u = dx * site.c + dz * site.s, v = dz * site.c - dx * site.s;
			V2 p;
			if (site.meadow) p = _last_meadow(-u, v + 285.0, x, z);
			else {
				p = _sound(u, -v, x, z);
				if (terraces && u > 8.0 && u < 170.0 && v < -130.0 && v > -288.0) p = _benches(p, u, -v, x, z);
			}
			if (p.x + sea_y > base.x) {
				lift = p.x + sea_y - base.x;
				base = V2(p.x + sea_y, p.y);
			}
		}
		return base;
	}
};
} // namespace zswestern
