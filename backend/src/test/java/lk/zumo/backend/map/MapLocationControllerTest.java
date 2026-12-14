package lk.zumo.backend.map;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;
import java.util.Optional;

import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Tests the endpoints with a fake repository, so no database is needed. */
@WebMvcTest(MapLocationController.class)
class MapLocationControllerTest {

    @Autowired
    private MockMvc mvc;

    @MockitoBean
    private MapLocationRepository repository;

    private final MapLocation ostrich =
            new MapLocation(2, "Ostrich", LocationType.ENCLOSURE, 6.856792, 79.872837);

    @Test
    void listsEveryLocationInTheShapeTheAppReads() throws Exception {
        given(repository.findAll()).willReturn(List.of(ostrich));

        mvc.perform(get("/api/map/locations"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(2))
                .andExpect(jsonPath("$[0].name").value("Ostrich"))
                .andExpect(jsonPath("$[0].type").value("ENCLOSURE"))
                .andExpect(jsonPath("$[0].latitude").value(6.856792))
                .andExpect(jsonPath("$[0].longitude").value(79.872837))
                .andExpect(jsonPath("$[0].verified").value(false));
    }

    @Test
    void filtersByType() throws Exception {
        given(repository.findByType(LocationType.ENCLOSURE)).willReturn(List.of(ostrich));

        mvc.perform(get("/api/map/locations").param("type", "ENCLOSURE"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1));
    }

    @Test
    void rejectsAnUnknownType() throws Exception {
        mvc.perform(get("/api/map/locations").param("type", "DRAGON"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void returnsOneLocation() throws Exception {
        given(repository.findById(2)).willReturn(Optional.of(ostrich));

        mvc.perform(get("/api/map/locations/2"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Ostrich"));
    }

    @Test
    void returns404ForAMissingLocation() throws Exception {
        given(repository.findById(999)).willReturn(Optional.empty());

        mvc.perform(get("/api/map/locations/999"))
                .andExpect(status().isNotFound());
    }
}
