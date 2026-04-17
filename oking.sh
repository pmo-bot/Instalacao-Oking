up() {
	echo Nao esta executando. Executando agora...
	/usr/local/bin/oking --console &
	export pid=$!
	echo Novo pid $pid salvando no arquivo...
	echo $pid >pid_oking.txt
	saved=$(head -n 1 pid_oking.txt)
	if [ $pid = $saved ]; then
		echo Pid salvo $saved
	else
		echo Falha ao salvar o pid
	fi
}

if [ -e pid_oking.txt ]; then
	line=$(head -n 1 pid_oking.txt)
	echo Pid obtido do arquivo $line
	if ps -p $line >/dev/null; then
		echo Ja esta executando com pid $line
		exit 0
	else
		up
	fi
else
	up
	exit 0
fi
