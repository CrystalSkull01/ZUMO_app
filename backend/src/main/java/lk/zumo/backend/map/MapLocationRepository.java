package lk.zumo.backend.map;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface MapLocationRepository extends JpaRepository<MapLocation, Integer> {

    List<MapLocation> findByType(LocationType type); // Spring writes the query from the name
}
