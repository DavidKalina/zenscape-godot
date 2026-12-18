#pragma once

#include "western_isles.h"
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

using namespace godot;

// One per CoastIsles. Only the scalar query updates last_lift. The batch
// calls keep their own lift flag for each sample.
class ZenScapeWesternIsles : public RefCounted {
	GDCLASS(ZenScapeWesternIsles, RefCounted)
	zswestern::Surface surface;
	double lift = 0;
	bool ready = false;
	bool brook_on = false;
	Rect2 tarn, valley;
	static zsland::V2 point(const Vector2 &v) { return zsland::V2(v.x, v.y); }
	template <typename T> static std::vector<T> copy_table(const Array &rows) {
		std::vector<T> result;
		result.reserve(rows.size());
		for (int i = 0; i < rows.size(); ++i) result.push_back(T(rows[i]));
		return result;
	}
	static void noise(zsland::FNL &n, int seed) {
		n.SetSeed(seed);
		n.SetNoiseType(zsland::FNL::NoiseType_OpenSimplex2S);
		n.SetFrequency(1.0f);
		n.SetFractalType(zsland::FNL::FractalType_None);
	}

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("version"), &ZenScapeWesternIsles::version);
		ClassDB::bind_method(D_METHOD("setup", "data"), &ZenScapeWesternIsles::setup);
		ClassDB::bind_method(D_METHOD("apply", "base", "x", "z"), &ZenScapeWesternIsles::apply);
		ClassDB::bind_method(D_METHOD("last_lift"), &ZenScapeWesternIsles::last_lift);
		ClassDB::bind_method(D_METHOD("apply_grid", "grid", "x0", "z0", "step", "nx", "nz", "pad"),
		                     &ZenScapeWesternIsles::apply_grid);
		ClassDB::bind_method(D_METHOD("halo", "field", "heights", "x0", "z0", "step", "n"), &ZenScapeWesternIsles::halo);
	}

public:
	int64_t version() const { return 10; }
	bool setup(const Dictionary &d) {
		auto &s = surface;
		s.shore = d["shore"];
		s.cave = d["cave"];
		const Array bands = d["bands"];
		if (s.shore.size() < 2 || bands.size() != 64 || ready) return false;
		for (int i = 0; i < bands.size(); ++i) s.bands.push_back(copy_table<Vector4>(bands[i]));
		s.skerries = copy_table<Vector4>(d["skerries"]);
		s.reefs = copy_table<Vector4>(d["reefs"]);
		s.coast_rocks = copy_table<Vector4>(d["coast_rocks"]);
		s.meadow_reefs = copy_table<Vector4>(d["meadow_reefs"]);
		s.north_rocks = copy_table<Vector4>(d["north"]);
		s.south_rocks = copy_table<Vector4>(d["south"]);
		s.crofts = copy_table<Vector3>(d["crofts"]);
		s.CENTRE = point(d["centre"]);
		s.HEAD = point(d["head"]);
		s.RUN = point(d["run"]);
		s.CREST = point(d["crest"]);
		s.LANDING = d["landing"];
		s.FALL_S = d["fall_s"];
		s.FALL_U = d["fall_u"];
		s.FALL_HEIGHT = d["fall_height"];
		s.sea_y = d["sea_y"];
		s.terraces = d["terraces"];
		s.box = d["box"];
		brook_on = d["brook_on"];
		tarn = d["tarn"];
		valley = d["valley"];
		noise(s.ridge_noise, int(int64_t(d["ridge_seed"])));
		noise(s.strand_noise, int(int64_t(d["strand_seed"])));
		const Array sites = d["sites"];
		for (int i = 0; i < sites.size(); i++) {
			const Dictionary row = sites[i];
			s.sites.push_back({double(row["x"]), double(row["z"]), double(row["c"]), double(row["s"]), double(row["radius"]),
			                   bool(row["meadow"])});
		}
		ready = true;
		return true;
	}
	double last_lift() const { return lift; }
	Vector2 apply(const Vector2 &base, double x, double z) {
		if (!ready) return base;
		const auto h = surface.apply(point(base), x, z, lift);
		return Vector2(h.x, h.y);
	}
	bool apply_grid(Dictionary grid, double x0, double z0, double step, int64_t nx, int64_t nz, int64_t pad) const {
		PackedFloat32Array hs = grid["heights"], ms = grid.get("meadows", PackedFloat32Array()),
		                   rs = grid.get("river", PackedFloat32Array());
		if (!ready || nx < 1 || nz < 1 || nx > hs.size() / nz || (!ms.is_empty() && ms.size() < nx * nz) ||
		    (!rs.is_empty() && rs.size() < nx * nz))
			return false;
		float *heights = hs.ptrw(), *meadows = ms.is_empty() ? nullptr : ms.ptrw(), *river = rs.is_empty() ? nullptr : rs.ptrw();
		for (int64_t j = 0; j < nz; j++)
			for (int64_t i = 0; i < nx; i++) {
				const double x = x0 + (i - pad) * step, z = z0 + (j - pad) * step;
				if (!surface.box.has_point(Vector2(x, z))) continue;
				const int64_t k = j * nx + i;
				double rise;
				const auto h = surface.apply({heights[k], meadows ? meadows[k] : 0.0}, x, z, rise);
				if (rise <= 0) continue;
				heights[k] = h.x;
				if (meadows) meadows[k] = h.y;
				if (river) {
					river[k] = 1000.0f;
					if (!brook_on) continue;
					if (tarn.has_point(Vector2(x, z))) {
						const auto water = surface.falls_channel(x, z);
						if (water.y > 0) river[k] = float(std::abs(water.x) - water.y);
					} else if (x > surface.SOURCE && x <= surface.LIP && valley.has_point(Vector2(x, z))) {
						const auto channel = surface.brook(x);
						river[k] = float(std::abs(z - channel.x) - channel.y);
					}
				}
			}
		grid["heights"] = hs;
		if (meadows) grid["meadows"] = ms;
		if (river) grid["river"] = rs;
		return true;
	}
	// The chunk's one-sample rim comes from the same field as the centre.
	// Keep the existing colour, normal and skirt pass in CoastIsles.
	Dictionary halo(Object *field, const PackedFloat32Array &heights, double x0, double z0, double step, int64_t n) const {
		Dictionary result;
		if (!ready || !field || n < 1 || n > heights.size() / n) return result;
		const int64_t w = n + 2;
		PackedFloat32Array hs, ms;
		PackedByteArray moved;
		hs.resize(w * w);
		ms.resize(w * w);
		moved.resize(w * w);
		const float *base = heights.ptr();
		float *h = hs.ptrw(), *m = ms.ptrw();
		uint8_t *mask = moved.ptrw();
		bool any = false;
		for (int64_t j = 0; j < w; ++j)
			for (int64_t i = 0; i < w; ++i) {
				const double x = x0 + (i - 1) * step, z = z0 + (j - 1) * step;
				const bool inner = i >= 1 && i <= n && j >= 1 && j <= n;
				const double y = inner ? double(base[(j - 1) * n + i - 1]) : double(field->call("height", x, z));
				const int64_t k = j * w + i;
				double rise = 0;
				zsland::V2 v(y, 0);
				if (surface.box.has_point(Vector2(x, z))) v = surface.apply(v, x, z, rise);
				h[k] = v.x;
				m[k] = v.y;
				mask[k] = rise > 0;
				if (inner && mask[k]) any = true;
			}
		if (any) {
			result["heights"] = hs;
			result["meadows"] = ms;
			result["moved"] = moved;
		}
		return result;
	}
};
