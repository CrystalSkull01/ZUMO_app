package lk.zumo.backend.map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/** The zoo map endpoints the mobile app calls. */
@RestController
@RequestMapping("/api/map/locations")
public class MapLocationController {

    private final MapLocationRepository repository;

    public MapLocationController(MapLocationRepository repository) {
        this.repository = repository;
    }

    /** Every place, or only one type: /api/map/locations?type=FOOD */
    @GetMapping
    public List<MapLocation> getAll(@RequestParam(required = false) LocationType type) {
        return type == null ? repository.findAll() : repository.findByType(type);
    }

    @GetMapping("/{id}")
    public ResponseEntity<MapLocation> getOne(@PathVariable Integer id) {
        return repository.findById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }
}
