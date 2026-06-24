package com.summarket.system.common.health;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.graphql.tester.AutoConfigureGraphQlTester;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.graphql.test.tester.GraphQlTester;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

@SpringBootTest
@AutoConfigureGraphQlTester
@Testcontainers
@ActiveProfiles("test")
class HealthGraphQLIntegrationTest {

  @Container
  static PostgreSQLContainer<?> postgres =
      new PostgreSQLContainer<>("postgres:16-alpine")
          .withDatabaseName("summarket_test")
          .withUsername("summarket")
          .withPassword("summarket");

  @DynamicPropertySource
  static void registerDataSource(DynamicPropertyRegistry registry) {
    registry.add("spring.datasource.url", postgres::getJdbcUrl);
    registry.add("spring.datasource.username", postgres::getUsername);
    registry.add("spring.datasource.password", postgres::getPassword);
  }

  @Autowired private GraphQlTester graphQlTester;

  @Test
  void healthQueryReturnsUp() {
    graphQlTester
        .document(
            """
            query {
              health {
                status
                database
                activeModules
                activeRoles
              }
            }
            """)
        .execute()
        .path("health.status")
        .entity(String.class)
        .isEqualTo("UP")
        .path("health.database")
        .entity(String.class)
        .isEqualTo("UP")
        .path("health.activeModules")
        .entity(Integer.class)
        .isEqualTo(8)
        .path("health.activeRoles")
        .entity(Integer.class)
        .isEqualTo(5);
  }
}
