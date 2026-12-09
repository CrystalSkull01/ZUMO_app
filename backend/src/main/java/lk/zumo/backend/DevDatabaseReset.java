package lk.zumo.backend;

import org.springframework.boot.flyway.autoconfigure.FlywayMigrationStrategy;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

/**
 * Dev only: wipes the database on every startup and rebuilds it from the
 * SQL files, so edits to an existing migration file take effect.
 * Active only with the "dev" profile. Never use against a real database.
 */
@Configuration
@Profile("dev")
public class DevDatabaseReset {

    @Bean
    public FlywayMigrationStrategy cleanThenMigrate() {
        return flyway -> {
            flyway.clean();    // delete everything in the database
            flyway.migrate();  // run all SQL files again from the start
        };
    }
}
