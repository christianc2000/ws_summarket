package com.summarket.system.auth.security;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.graphql.tester.AutoConfigureHttpGraphQlTester;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.graphql.test.tester.HttpGraphQlTester;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@AutoConfigureHttpGraphQlTester
@Testcontainers
@ActiveProfiles("test")
class AuthGraphQLIntegrationTest {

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

  @Autowired private HttpGraphQlTester graphQlTester;

  @Test
  void loginMeAndCreateCompany() {
    String accessToken =
        graphQlTester
            .document(
                """
                mutation {
                  login(input: { email: "admin@summarket.local", password: "ChangeMe123!" }) {
                    accessToken
                    expiresIn
                    user { email permissions }
                  }
                }
                """)
            .execute()
            .path("login.accessToken")
            .entity(String.class)
            .get();

    graphQlTester
        .mutate()
        .headers(headers -> headers.setBearerAuth(accessToken))
        .build()
        .document(
            """
            query {
              me { email }
              modules { code }
              companies { id }
            }
            """)
        .execute()
        .path("me.email")
        .entity(String.class)
        .isEqualTo("admin@summarket.local")
        .path("modules")
        .entityList(Object.class)
        .hasSizeGreaterThan(0)
        .path("companies")
        .entityList(Object.class)
        .hasSize(0);

    graphQlTester
        .mutate()
        .headers(headers -> headers.setBearerAuth(accessToken))
        .build()
        .document(
            """
            mutation {
              createCompany(input: {
                legalName: "Acme Corp"
                taxId: "20123456789"
                countryCode: "PE"
              }) {
                id
                legalName
                taxId
              }
            }
            """)
        .execute()
        .path("createCompany.legalName")
        .entity(String.class)
        .isEqualTo("Acme Corp")
        .path("createCompany.taxId")
        .entity(String.class)
        .isEqualTo("20123456789");
  }

  @Test
  void protectedQueryWithoutTokenIsForbidden() {
    graphQlTester
        .document("query { companies { id } }")
        .execute()
        .errors()
        .satisfy(
            errors ->
                org.assertj.core.api.Assertions.assertThat(errors)
                    .anyMatch(error -> error.getMessage().contains("Access denied")));
  }
}
