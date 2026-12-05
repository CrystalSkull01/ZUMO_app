package lk.zumo.backend.map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/map/locations")
public class MapLocationController {

    private final MapLocationRepository repository;

    public MapLocationController(MapLocationRepository repository) {
        this.repository = repository;
    }

    @GetMapping
    public List<MapLocation> getAll(@RequestParam(required = false) String type) {
        if (type == null || type.isBlank()) {
            return repository.findAll();
        }
        return repository.findByType(type.toUpperCase());
    }

    @GetMapping("/{id}")
    public ResponseEntity<MapLocation> getOne(@PathVariable Integer id) {
        return repository.findById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }
}