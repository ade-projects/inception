COMPOSE_FILE = srcs/docker-compose.yml
DATA_DIR     = /home/adeestev/data

all: up

up:
	@echo "Creating data directories..."
	@mkdir -p $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress
	@echo "Building images and starting containers..."
	@docker compose -f $(COMPOSE_FILE) up -d --build

down:
	@echo "Stopping and removing containers and network..."
	@docker compose -f $(COMPOSE_FILE) down

start:
	@echo "Starting containers..."
	@docker compose -f $(COMPOSE_FILE) start

stop:
	@echo "Stopping running containers..."
	@docker compose -f $(COMPOSE_FILE) stop

logs:
	@echo "Streaming container logs..."
	@docker compose -f $(COMPOSE_FILE) logs -f

ps:
	@echo "Checking container status..."
	@docker compose -f $(COMPOSE_FILE) ps

clean:
	@echo "Removing containers, volumes and images..."
	@docker compose -f $(COMPOSE_FILE) down -v --rmi all

fclean: clean
	@echo "Prunning unused Docker system resources..."
	@docker system prune -af --volumes
	@sudo rm -rf $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress

re: fclean all

.PHONY: all up down start stop logs ps clean fclean re
