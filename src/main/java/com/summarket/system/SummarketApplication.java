package com.summarket.system;

import com.summarket.system.common.config.BootstrapProperties;
import com.summarket.system.common.config.JwtProperties;
import com.summarket.system.common.config.SecurityProperties;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;

@SpringBootApplication
@EnableConfigurationProperties({
  SecurityProperties.class,
  JwtProperties.class,
  BootstrapProperties.class
})
public class SummarketApplication {

    public static void main(String[] args) {
        SpringApplication.run(SummarketApplication.class, args);
    }
}
